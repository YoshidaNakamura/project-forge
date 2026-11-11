extends RefCounted

## The shift-one code (teardown 85, fault 10; build 67).
##
## A full run takes about an hour, and only the last card showed a code. A
## tester who stopped after shift one had nothing to paste. Now shift one's
## closing card shows a code of its own, FS1-XXXX-XXXX, with a line saying
## shift two is next (11/11; it used to welcome a stop there - see
## test_shift_one_next.gd). It must never pass for a full-run code (FRG): the
## 30/11 gate counts only full runs, and tools/check_completion_code.py counts
## the two apart. The vectors come from that file, the reference.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const CODE_PATH := "res://scripts/app/completion_code.gd"
const AUDIO_PLAYERS := ["TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
## [filed report index, canonical, refused pins, language, pad, salt, code]
const VECTORS := [
	[0, false, 0, "en", false, 0, "FS1-G000-00GG"],
	[1, true, 4, "vi", true, 12345, "FS1-KGSG-743A"],
	[2, false, 7, "zh_CN", false, 16383, "FS1-MVHZ-ZX10"],
	[3, false, 1, "ja", true, 777, "FS1-PC83-15KX"],
]
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"


func run(a) -> void:
	var Code = load(CODE_PATH)
	_test_vectors(a, Code)
	_test_the_two_kinds_never_cross(a, Code)
	_test_shift_one_closing_card_shows_the_code(a, Code)


func _test_vectors(a, Code) -> void:
	for v in VECTORS:
		var code: String = Code.encode_shift_one(v[0], v[1], v[2], v[3], v[4], v[5])
		a.equals(code, v[6], "encode_shift_one%s agrees with the reference" % str(v.slice(0, 6)))
		var back: Dictionary = Code.decode_shift_one(v[6])
		a.is_true(bool(back.get("ok", false)), "%s decodes" % v[6])
		a.equals(int(back.get("report", -1)), v[0], "%s names the filed report" % v[6])
		a.equals(bool(back.get("canonical", not v[1])), v[1], "%s says canonical or not" % v[6])
		a.equals(int(back.get("refused_bucket", -1)), Code.refused_bucket(v[2]), "%s carries its refused pins" % v[6])
		a.equals(String(back.get("lang", "")), v[3], "%s names its language" % v[6])
		a.equals(bool(back.get("pad", not v[4])), v[4], "%s says pad or not" % v[6])
		a.equals(int(back.get("salt", -1)), v[5], "%s keeps its salt" % v[6])
	a.is_true(bool(Code.decode_shift_one(" fs1 kgsg 743a ").get("ok", false)), "A shift-one code typed loosely still reads")
	for slip in ["FSI-KGSG-743A", "FSL-KGSG-743A", "F51-KGSG-743A", "KGSG-743A"]:
		a.is_true(bool(Code.decode_shift_one(slip).get("ok", false)), "%s reads (a prefix slip, or none)" % slip)
	a.equals(bool(Code.decode_shift_one("XYZ-KGSG-743A").get("ok", true)), false, "Another prefix does not")


func _test_the_two_kinds_never_cross(a, Code) -> void:
	for v in VECTORS:
		a.equals(bool(Code.decode(v[6]).get("ok", true)), false, "%s is not a full-run code" % v[6])
		var bare := String(v[6]).replace("FS1-", "")
		a.equals(bool(Code.decode(bare).get("ok", true)), false, "...not even without its prefix (%s)" % bare)
	for full in ["FRG-8000-0181", "FRG-FRDG-757Y", "FRG-DDSZ-ZZVV", "FRG-AP43-16R9"]:
		a.equals(bool(Code.decode_shift_one(full).get("ok", true)), false, "%s is not a shift-one code" % full)
		a.equals(bool(Code.decode_shift_one(full.replace("FRG-", "")).get("ok", true)), false,
			"...not even without its prefix")


## Shift one's closing card: the code, whose report and verdict are the ones
## filed, and the line inviting a stop. The same code if the card comes back;
## none on shift two's card.
func _test_shift_one_closing_card_shows_the_code(a, Code) -> void:
	var root := "user://saves_test_shift_one_code_%d" % Time.get_ticks_usec()
	var main = _boot(a, root)
	if main == null:
		return
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	main._refused_pins = 4
	var reports: Array = main.content.get("reports", [])
	var filed := String((reports[1] as Dictionary).get("id", ""))
	var canonical := bool((reports[1] as Dictionary).get("is_canonical", false))
	main._record_pillar(filed)
	main._present_chapter_end()
	var body := String(main.dialogue.body_label.text)
	var found := RegEx.create_from_string(FS1).search(body)
	a.is_true(found != null, "Shift one's closing card shows a shift-one code")
	a.is_true(body.contains(main.tr(main.SHIFT_ONE_CODE_HINT)), "...and says shift two is next")
	a.is_true(RegEx.create_from_string("FRG-").search(body) == null, "...and no full-run code")
	if found != null:
		var back: Dictionary = Code.decode_shift_one(found.get_string())
		a.is_true(bool(back.get("ok", false)), "The code checks")
		a.equals(int(back.get("report", -1)), 1, "...naming the report filed")
		a.equals(bool(back.get("canonical", not canonical)), canonical, "...and whether it was the true one")
		a.equals(int(back.get("refused_bucket", -1)), Code.refused_bucket(4), "...and the refused pins")
		a.equals(String(back.get("lang", "")), "en", "...and the language")
		main.dialogue.dismiss()
		main._present_chapter_end()
		var again := RegEx.create_from_string(FS1).search(String(main.dialogue.body_label.text))
		a.is_true(again != null and again.get_string() == found.get_string(), "Shown again, the same code")
	main.dialogue.dismiss()

	# Shift two's closing card carries none.
	_work_the_shift(main)
	a.equals(main.advance_to_next_chapter(), true, "On to shift two")
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	main._record_pillar(String(((main.content.get("reports", []) as Array)[0] as Dictionary).get("id", "")))
	main._present_chapter_end()
	a.is_true(RegEx.create_from_string(FS1).search(String(main.dialogue.body_label.text)) == null,
		"Shift two's closing card shows no shift-one code")
	_cleanup(main)

	# A player with a finished run on record has a full-run code already.
	var again_root := "user://saves_test_shift_one_code_done_%d" % Time.get_ticks_usec()
	var replayer = _boot(a, again_root)
	if replayer == null:
		return
	replayer.progress.record_ending("redirect", [])
	replayer._dismiss_title()
	replayer._dialogue_queue.clear()
	replayer.dialogue.dismiss()
	replayer._record_pillar(filed)
	replayer._present_chapter_end()
	a.is_true(RegEx.create_from_string(FS1).search(String(replayer.dialogue.body_label.text)) == null,
		"No shift-one code for a player who has finished a run")
	_cleanup(replayer)


func _work_the_shift(main) -> void:
	for _pass in 24:
		var moved := false
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
			if String(action.get("id", "")) in main.chapter.applied_interactions:
				continue
			if not main.interaction.conditions_met(action, main.chapter.flags):
				continue
			main.commit_interaction(InteractionResult.from_content(action))
			moved = true
			break
		if not moved:
			return


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
