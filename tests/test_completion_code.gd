extends RefCounted

## The completion code: proof that a beta tester played to an ending, and the
## few facts the beta's gates need (01/11: fifty real responses before
## Christmas, counted by code). FRG-XXXX-XXXX on the sign-off card; the tester
## pastes it into the form. No personal data, nothing sent by the game. The
## vectors come from tools/check_completion_code.py, the reference the form
## answers are checked with: the game must agree with it bit for bit.

const AUDIO_PLAYERS := ["TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
const CODE_PATH := "res://scripts/app/completion_code.gd"
## [ending, true conclusions, refused pins, language, pad, salt, code]
const VECTORS := [
	["accept_command", 0, 0, "en", false, 0, "FRG-8000-0181"],
	["redirect", 3, 4, "vi", true, 12345, "FRG-FRDG-757Y"],
	["destroy_weapon", 2, 7, "zh_CN", false, 16383, "FRG-DDSZ-ZZVV"],
	["blame_workers", 1, 1, "ja", true, 777, "FRG-AP43-16R9"],
]
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const BUCKETS := {0: 0, 1: 1, 2: 1, 3: 2, 5: 2, 6: 3, 40: 3}


func run(a) -> void:
	a.is_true(ResourceLoader.exists(CODE_PATH), "The game has a completion code")
	if not ResourceLoader.exists(CODE_PATH):
		return
	var Code = load(CODE_PATH)
	_test_vectors(a, Code)
	_test_corruption(a, Code)
	_test_buckets(a, Code)
	_test_sign_off_shows_the_code(a, Code)
	_test_refused_pins_are_kept(a)


func _test_vectors(a, Code) -> void:
	for v in VECTORS:
		var code: String = Code.encode(v[0], v[1], v[2], v[3], v[4], v[5])
		a.equals(code, v[6], "encode%s agrees with the reference" % str(v.slice(0, 6)))
		var back: Dictionary = Code.decode(v[6])
		a.is_true(bool(back.get("ok", false)), "%s decodes" % v[6])
		a.equals(String(back.get("ending", "")), v[0], "%s names its ending" % v[6])
		a.equals(int(back.get("true_count", -1)), v[1], "%s counts its true conclusions" % v[6])
		a.equals(int(back.get("refused_bucket", -1)), Code.refused_bucket(v[2]), "%s carries its refused pins" % v[6])
		a.equals(String(back.get("lang", "")), v[3], "%s names its language" % v[6])
		a.equals(bool(back.get("pad", false)), v[4], "%s says pad or not" % v[6])
		a.equals(int(back.get("salt", -1)), v[5], "%s keeps its salt" % v[6])
	# Typed by hand: lower case, O for 0, spaces, no dashes.
	var loose: Dictionary = Code.decode(" frg frdg 757y ")
	a.is_true(bool(loose.get("ok", false)), "A code typed loosely still reads")
	a.is_true(bool(Code.decode("FRG-8OOO-O181").get("ok", false)), "O is read as 0")


func _test_corruption(a, Code) -> void:
	for v in VECTORS.slice(0, 3):
		var body := String(v[6]).replace("FRG-", "").replace("-", "")
		var survivors := 0
		for i in body.length():
			for ch in ALPHABET:
				if ch == body[i]:
					continue
				var changed := body.substr(0, i) + ch + body.substr(i + 1)
				if bool(Code.decode(changed).get("ok", false)):
					survivors += 1
		a.equals(survivors, 0, "Every one-character slip in %s is caught" % v[6])
	for junk in ["", "FRG-", "hello", "FRG-12345-678", "FRG-UUUU-UUUU"]:
		a.is_true(not bool(Code.decode(junk).get("ok", true)), "'%s' is no code" % junk)


func _test_buckets(a, Code) -> void:
	for count in BUCKETS:
		a.equals(Code.refused_bucket(count), BUCKETS[count], "%d refused pins fall in bucket %d" % [count, BUCKETS[count]])


func _test_sign_off_shows_the_code(a, Code) -> void:
	var main = _boot("user://saves_test_completion_%d" % Time.get_ticks_usec())
	main._dismiss_title()
	main._dialogue_queue.clear()
	if main.dialogue != null:
		main.dialogue.dismiss()
	main.pillars = [
		{"chapter_id": "a", "hypothesis": "x", "is_canonical": true},
		{"chapter_id": "b", "hypothesis": "y", "is_canonical": true},
		{"chapter_id": "c", "hypothesis": "z", "is_canonical": false},
	]
	main._ending = {"id": "redirect", "ok": true, "title": "T", "cards": []}
	main._refused_pins = 4
	main._present_ending_close()
	var body := String(main.dialogue.body_label.text) if main.dialogue != null else ""
	var found := RegEx.create_from_string("FRG-[0-9A-Z]{4}-[0-9A-Z]{4}").search(body)
	a.is_true(found != null, "The sign-off card shows a completion code")
	if found != null:
		var back: Dictionary = Code.decode(found.get_string())
		a.is_true(bool(back.get("ok", false)), "and it checks")
		a.equals(String(back.get("ending", "")), "redirect", "naming the ending reached")
		a.equals(int(back.get("true_count", -1)), 2, "the true conclusions filed")
		a.equals(int(back.get("refused_bucket", -1)), 2, "the refused pins")
		a.equals(String(back.get("lang", "")), "en", "and the language")
		main.dialogue.dismiss()
		main._present_ending_close()
		var again := RegEx.create_from_string("FRG-[0-9A-Z]{4}-[0-9A-Z]{4}").search(String(main.dialogue.body_label.text))
		a.is_true(again != null and again.get_string() == found.get_string(),
			"A sign-off shown again shows the same code, not a new one")
	_cleanup(main)


func _test_refused_pins_are_kept(a) -> void:
	var root := "user://saves_test_refused_pins_%d" % Time.get_ticks_usec()
	var main = _boot(root)
	main._dismiss_title()
	a.equals(int(main._refused_pins), 0, "A run starts with no refused pins")
	a.is_true(main.board_ui.has_signal("pin_refused"), "The case board says when it refuses a pin")
	# A person is context, not evidence: ACTOR refuses Mara.
	a.is_true(not main.board_ui._pin("actor", "mara"), "ACTOR refuses a person")
	a.equals(int(main._refused_pins), 1, "Main counts the refusal")
	a.equals(int(main.make_snapshot().get("refused_pins", -1)), 1, "and the checkpoint carries it")
	# A record is a shift with something done in it (R4-12).
	main.commit_interaction(load("res://scripts/core/interaction_result.gd").from_content(
		main._find_interaction("log_seal")))
	a.is_true(main.saves.save_stable(main.make_snapshot()).get("ok", false), "The run is on disk")
	_free(main)
	var again = _boot(root)
	a.equals(int(again._refused_pins), 1, "A reload keeps the count")
	_cleanup(again)


func _boot(root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(root)
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _free(main) -> void:
	main._set_paused(false)
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()


func _cleanup(main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null:
		main.settings.clear()
	_free(main)
