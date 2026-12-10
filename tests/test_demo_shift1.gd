extends RefCounted

## The shift-one web demo (batch 43; written by Claude from the brief before
## Cursor's change). The export presets are tests/test_demo_presets.gd. Under
## the feature demo_shift1 shift one plays as it does now; filing its report
## brings a demo end card instead of the road to shift two: the shift's own
## closing words, a line that this demo covers only shift one, the first of
## three, the FS1 code and the form key. Shift two and three are never
## loaded. CONTINUE on a filed shift-one save comes back to that card with the
## same code. A full-game save already past shift one is left untouched until
## the player confirms NEW GAME. The full game is unchanged.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const CompletionCode := preload("res://scripts/app/completion_code.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const ContentLoader := preload("res://scripts/content/content_loader.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const TextFits := preload("res://tests/test_text_fits_panels.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")

const AUDIO_PLAYERS := ["TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const DEMO_END_EN := "Shift one is done. This demo covers only shift one, the first of the game's three shifts."
const LATER_SAVE_EN := "This demo plays shift one only. Your record from a later shift stays saved. NEW GAME erases it."
const LANGS := ["vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
## Words a demo card must not carry: a store, a price, a date, a promise.
const PROMISE_WORDS := ["itch", "steam", "epic", "store", "price", "free", "buy", "$", "release",
	"coming", "soon", "full game", "next game", "follow", "wishlist", "2026", "2027", "shift four"]

var _S = null
var _chapter_ids: Array[String] = []


func run(a) -> void:
	_S = load("res://scripts/app/settings_service.gd")
	_read_chapter_ids(a)
	_flags(a)
	_progress_keeps_the_code(a)
	_pin(1)
	_demo_end_card(a)
	_later_save_is_left_alone(a)
	_replay_request_stays_in_shift_one(a)
	_old_fixture_opens(a)
	_english(a)
	for pin in [0, -1]:
		_pin(pin)
		_full_game_unchanged(a, pin)
	_pin(-1)
	TranslationServer.set_locale("en")


func _pin(value: int) -> void:
	if _S != null:
		_S.set("demo_forced", value)


func _read_chapter_ids(a) -> void:
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/chapters.json"))
	for path in (listed as Dictionary).get("chapters", []):
		var loaded: Dictionary = ContentLoader.load_chapter(String(path))
		_chapter_ids.append(String((loaded.get("value", {}) as Dictionary).get("id", "")))
	a.equals(_chapter_ids.size(), 3, "three shifts are registered")


# ------------------------------------------------------------------ flags

func _flags(a) -> void:
	a.equals(str(_S.get("DEMO_FEATURE")), "demo_shift1", "the demo's export feature is demo_shift1")
	a.equals(_S.get("demo_forced"), -1, "demo_forced starts at -1 (ask OS.has_feature)")
	for row in [[0, false], [1, true], [-1, false]]:
		_pin(int(row[0]))
		a.equals(_S.call("demo_build"), row[1], "demo_forced %d: demo_build() is %s" % [row[0], row[1]])
		a.equals(SettingsService.store_build(), false, "demo_forced %d: the demo is no store build" % row[0])
		a.equals(SettingsService.portal_build(), false, "demo_forced %d: ...and no portal build" % row[0])
	_pin(-1)


# ------------------------------------------------------- progress service

func _progress_keeps_the_code(a) -> void:
	var path := "user://test_demo_progress_%d.json" % Time.get_ticks_usec()
	var p = ProgressService.new(path)
	a.equals(String(p.call("shift_one_code")), "", "no shift-one code kept at first")
	p.call("record_shift_one_code", "FRG-8000-0181")
	a.equals(String(p.call("shift_one_code")), "", "a full-run code is not kept as the shift-one code")
	p.call("record_shift_one_code", "FS1-KGSG-743B")
	a.equals(String(p.call("shift_one_code")), "", "a shift-one code with a bad check is not kept")
	p.call("record_shift_one_code", "FS1-KGSG-743A")
	a.equals(String(p.call("shift_one_code")), "FS1-KGSG-743A", "a valid FS1 code is kept")
	var again = ProgressService.new(path)
	again.load_progress()
	a.equals(String(again.call("shift_one_code")), "FS1-KGSG-743A", "...and is read back from progress.json")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	a.equals(String((raw as Dictionary).get("shift_one_code", "")), "FS1-KGSG-743A", "...under the key shift_one_code")
	again.call("forget_shift_one_code")
	a.equals(String(again.call("shift_one_code")), "", "forget_shift_one_code() drops it")
	raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	a.is_true(not (raw as Dictionary).has("shift_one_code"), "...and the key is gone from the file (omitted when empty)")
	var bad := FileAccess.open(path, FileAccess.WRITE)
	bad.store_string("{\"endings_seen\": [], \"shift_one_code\": 7}")
	bad.close()
	var garbage = ProgressService.new(path)
	a.equals(garbage.load_progress().get("ok"), true, "garbage under shift_one_code still loads")
	a.equals(String(garbage.call("shift_one_code")), "", "...as no code")
	garbage.clear()
	var fresh = ProgressService.new("user://test_demo_progress_none_%d.json" % Time.get_ticks_usec())
	fresh.record_milestone(ProgressService.BEGAN)
	var plain: Variant = JSON.parse_string(FileAccess.get_file_as_string(fresh._path))
	a.is_true(not (plain as Dictionary).has("shift_one_code"), "a progress file with no code has no such key (old shape kept)")
	fresh.clear()


# -------------------------------------------------------------- the card

func _demo_end_card(a) -> void:
	var root := "user://saves_test_demo_card_%d" % Time.get_ticks_usec()
	var main = _boot(a, root)
	if main == null:
		return
	main._dismiss_title()
	main._refused_pins = 4
	var reports: Array = main.content.get("reports", [])
	var filed := String((reports[1] as Dictionary).get("id", ""))
	var canonical := bool((reports[1] as Dictionary).get("is_canonical", false))
	_file_shift_one(main, filed)
	var card := _pump_to_card(main)
	var closing: Dictionary = main.content.get("chapter_end", {})
	var body := String(card.get("body", ""))
	a.equals(String(card.get("title", "")), String(closing.get("title", "")), "demo: the card after filing is shift one's closing card")
	a.is_true(body.contains(String(closing.get("body", "##"))), "demo: ...with the shift's own closing words")
	a.is_true(body.contains(DEMO_END_EN), "demo: ...and the line that this demo covers only shift one")
	# T7 (10/12): the form line is the send line; "note it down" waits for a
	# tab that did not open (tests/test_fs1_end_card.gd).
	a.is_true(body.contains(main.tr(main.FORM_SEND_LINE)), "demo: ...and the line about the form")
	a.is_true(not body.contains(main.tr(main.COMPLETION_CODE_HINT)), "demo: ...not 'note it down' before a tab fails")
	a.is_true(not body.contains(main.tr(main.SHIFT_ONE_CODE_HINT)), "demo: no 'Shift two is next' line")
	a.is_true(not body.contains(String(closing.get("continue_line", "##"))), "demo: no line inviting the next shift")
	a.is_true(not body.contains(main.tr(main.FOLLOW_LINE)), "demo: no follow line")
	a.is_true(not body.contains("FRG-"), "demo: no full-run code")
	var lower := body.to_lower()
	for word in PROMISE_WORDS:
		a.is_true(not lower.contains(word), "demo: the card does not say '%s'" % word)
	var found := RegEx.create_from_string(FS1).search(body)
	a.is_true(found != null, "demo: the card shows an FS1 code")
	if found == null:
		_cleanup(main)
		return
	var code := found.get_string()
	a.is_true(body.contains((main.tr(main.SHIFT_ONE_CODE_LINE) % "").strip_edges() + "\n" + code),
		"demo: ...on its own line, under the SHIFT ONE CODE name")
	var back: Dictionary = CompletionCode.decode_shift_one(code)
	a.is_true(bool(back.get("ok", false)), "demo: the code checks")
	a.equals(int(back.get("report", -1)), 1, "demo: ...naming the report filed")
	a.equals(bool(back.get("canonical", not canonical)), canonical, "demo: ...and whether it was the true one")
	a.equals(int(back.get("refused_bucket", -1)), CompletionCode.refused_bucket(4), "demo: ...and the refused pins")
	a.equals(String(back.get("lang", "")), "en", "demo: ...and the language")
	a.equals(String(main._card_form_code), code, "demo: the form key opens the form for this code")
	a.is_true(main.form_url(code, "").contains(code), "demo: the form link carries the code")
	a.equals(String(main.dialogue.form_pair), main.tr(main.FORM_KEY), "demo: the card names the O key")
	a.is_true(String(main.dialogue.ceremony_keys).contains(main.tr(main.NEW_GAME_KEYS)), "demo: the card's key row offers R new game")
	a.is_true(not String(main.dialogue.ceremony_keys).contains(main.tr(DialoguePanelScript.CEREMONY_CONTINUE)), "demo: ...not ENTER continue")
	a.equals(String(main.progress.call("shift_one_code")), code, "demo: the code is kept in progress")
	# ENTER and ESC: the card comes back, shift two never loads.
	for i in 4:
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
		a.equals(String(main.content.get("id", "")), _chapter_ids[0], "demo: dismissal %d stays in shift one" % i)
		a.equals(main.chapter_paths.find(main.chapter_path), 0, "demo: ...on shift one's path")
		a.equals(main.dialogue.visible, true, "demo: ...and the card is up again")
		var shown := RegEx.create_from_string(FS1).search(String(main.dialogue.body_label.text))
		a.is_true(shown != null and shown.get_string() == code, "demo: ...with the same code")
	a.equals(main.advance_to_next_chapter(), false, "demo: advance_to_next_chapter() refuses")
	a.equals(String(main.content.get("id", "")), _chapter_ids[0], "demo: ...and nothing moved")
	main.progress.record_ending("redirect", [])
	main._unhandled_input(_key(KEY_2))
	a.equals(main.progress.consume_replay_request(), {}, "demo: digit 2 on the card asks for no replay")
	a.equals(String(main.content.get("id", "")), _chapter_ids[0], "demo: ...and stays in shift one")
	_shutdown(main)

	# CONTINUE after closing the tab: straight to the card, the same code.
	var back_in = _boot(a, root)
	if back_in == null:
		return
	a.equals(String(back_in.content.get("id", "")), _chapter_ids[0], "demo, reopened: shift one is loaded")
	a.is_true(not back_in._resume_label().is_empty(), "demo, reopened: the title offers to continue")
	a.equals(String(back_in.title_screen.current().get("action", "")), "start", "demo, reopened: CONTINUE is the first entry")
	back_in._dismiss_title()
	a.equals(back_in.dialogue.visible, true, "demo, CONTINUE: a card is up")
	a.equals(String(back_in.dialogue.speaker_label.text), String(closing.get("title", "")), "demo, CONTINUE: the demo end card")
	var again := RegEx.create_from_string(FS1).search(String(back_in.dialogue.body_label.text))
	a.is_true(again != null and again.get_string() == code, "demo, CONTINUE: the same code (%s)" % code)
	a.is_true(String(back_in.dialogue.body_label.text).contains(DEMO_END_EN), "demo, CONTINUE: the demo line")
	back_in.dialogue.dismiss()
	back_in._on_dialogue_dismissed()
	a.equals(String(back_in.content.get("id", "")), _chapter_ids[0], "demo, CONTINUE: dismissing stays in shift one")
	# R on the card: the first press only warns (batch 57), the second starts
	# a new game in shift one, the kept code gone with it.
	_detach(back_in)
	# The card's words all out, as after a moment on screen: R waits for them (batch 57 r2).
	back_in.dialogue._finish_reveal()
	back_in.dialogue._veiling = false
	back_in._unhandled_input(_key(KEY_R))
	a.equals(String(back_in.progress.call("shift_one_code")), code, "demo: the first R on the card keeps the code")
	a.equals(back_in.progress.consume_replay_request(), {}, "demo: ...and asks for no new game")
	back_in._unhandled_input(_key(KEY_R))
	a.equals(String(back_in.saves.peek_chapter_id().get("chapter_id", "")), "", "demo: R on the card clears the save")
	a.equals(String(back_in.progress.call("shift_one_code")), "", "demo: ...and the kept code")
	a.equals(back_in.progress.consume_replay_request(), {"chapter_index": 0, "pillars": []}, "demo: ...and asks for a new game in shift one")
	_cleanup(back_in)


# ------------------------------------------- a full-game save past shift one

func _later_save_is_left_alone(a) -> void:
	var root := "user://saves_test_demo_later_%d" % Time.get_ticks_usec()
	_pin(0)
	var full = _boot(a, root)
	if full == null:
		_pin(1)
		return
	full._dismiss_title()
	_file_shift_one(full, String(((full.content.get("reports", []) as Array)[0] as Dictionary).get("id", "")))
	a.equals(full.advance_to_next_chapter(), true, "full game: on to shift two")
	full._dialogue_queue.clear()
	full.dialogue.dismiss()
	_commit_first(full)
	full.saves.save_stable(full.make_snapshot())
	full.progress.record_ending("redirect", [])
	full.progress.record_completion_code("FRG-8000-0181")
	_shutdown(full)
	var check = _boot(a, root)
	if check != null:
		a.equals(String(check.content.get("id", "")), _chapter_ids[1], "full game: the fixture is a shift-two save")
		_shutdown(check)
	var before := _hashes(root)
	a.is_true(before.size() >= 2, "the shift-two save is on disk (%d files)" % before.size())

	_pin(1)
	var demo = _boot(a, root)
	if demo == null:
		return
	a.equals(String(demo.content.get("id", "")), _chapter_ids[0], "demo on a shift-two save: shift one is loaded, not shift two")
	a.equals(demo.chapter_paths.find(demo.chapter_path), 0, "demo on a shift-two save: ...shift one's path")
	a.equals(demo.title_screen.visible, true, "demo on a shift-two save: the title is up")
	var actions: Array = []
	for entry in demo.title_screen.entries:
		actions.append(String((entry as Dictionary).get("action", "")))
	a.equals(actions.size() > 0 and actions[0] == "restart", true, "demo on a shift-two save: NEW GAME is the first entry (%s)" % str(actions))
	a.is_true(not actions.has("start"), "demo on a shift-two save: no BEGIN or CONTINUE entry")
	a.is_true(not actions.has("replay"), "demo on a shift-two save: no REPLAY entries")
	a.is_true(actions.has("settings"), "demo on a shift-two save: SETTINGS is still there")
	a.is_true(demo.recovery_notice != null and demo.recovery_notice.visible, "demo on a shift-two save: a notice is up")
	if demo.recovery_notice != null:
		var label := demo.recovery_notice.get_node_or_null("Label") as Label
		a.equals(label.text if label != null else "", LATER_SAVE_EN, "demo on a shift-two save: ...saying the demo plays shift one only")
	a.equals(_hashes(root), before, "demo on a shift-two save: boot changed no save file")
	demo._activate_title_choice()
	a.equals(_hashes(root), before, "demo on a shift-two save: one press of NEW GAME only arms it")
	a.equals(demo.title_screen.visible, true, "demo on a shift-two save: ...and the title stays")
	demo._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	# Twice: in the full game the first press of a digit arms the replay and
	# the second confirms it (verifier, 18/11: one press did not pin the guard).
	demo._unhandled_input(_key(KEY_2))
	demo._unhandled_input(_key(KEY_2))
	a.equals(demo.progress.consume_replay_request(), {}, "demo on a shift-two save: digit 2, pressed twice, asks for no replay")
	a.equals(_hashes(root), before, "demo on a shift-two save: focus out and digit keys changed no save file")
	a.equals(String(demo.stored_completion_code()), "FRG-8000-0181", "demo on a shift-two save: the full run's code is still kept")
	a.equals(demo.progress.replay_unlocked(), true, "demo on a shift-two save: ...and its ending")
	_shutdown(demo)
	a.equals(_hashes(root), before, "demo closed: the shift-two save is as it was")

	# The full game still continues it.
	_pin(0)
	var full_again = _boot(a, root)
	if full_again != null:
		a.equals(String(full_again.content.get("id", "")), _chapter_ids[1], "full game after the demo: CONTINUE SHIFT TWO is still there")
		_shutdown(full_again)
	_pin(1)

	# NEW GAME confirmed: only now is the save erased, for a fresh shift one.
	var chooser = _boot(a, root)
	if chooser == null:
		return
	_detach(chooser)
	chooser._activate_title_choice()
	chooser._activate_title_choice()
	a.equals(String(chooser.saves.peek_chapter_id().get("chapter_id", "")), "", "demo: NEW GAME confirmed clears the later save")
	a.equals(chooser.progress.consume_replay_request(), {"chapter_index": 0, "pillars": []}, "demo: ...for a new game in shift one")
	_cleanup(chooser)


func _replay_request_stays_in_shift_one(a) -> void:
	var root := "user://saves_test_demo_replay_%d" % Time.get_ticks_usec()
	var p = ProgressService.new(root + "_progress.json")
	p.request_replay(2, [])
	var main = _boot(a, root)
	if main == null:
		return
	a.equals(String(main.content.get("id", "")), _chapter_ids[0], "demo: a replay request for shift three boots shift one")
	_cleanup(main)


func _old_fixture_opens(a) -> void:
	var root := "user://saves_test_demo_b84_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))
	var file := FileAccess.open(root + "/checkpoint.json", FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/fixtures/checkpoints/build84.json"))
	file.close()
	var main = _boot(a, root)
	if main == null:
		return
	a.is_true(main.recovery_notice == null or not main.recovery_notice.visible, "demo on build 84's shift-one save: no notice")
	a.equals(String(main.content.get("id", "")), _chapter_ids[0], "demo on build 84's save: shift one")
	a.is_true(not main._resume_label().is_empty(), "demo on build 84's save: CONTINUE is offered")
	a.equals(String(main.title_screen.current().get("action", "")), "start", "demo on build 84's save: ...first")
	_cleanup(main)


# ------------------------------------------------------------- the words

func _english(a) -> void:
	var consts: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	a.equals(String(consts.get("DEMO_END_LINE", "")), DEMO_END_EN, "main.gd DEMO_END_LINE is the reviewed English")
	a.equals(String(consts.get("DEMO_LATER_SAVE_NOTE", "")), LATER_SAVE_EN, "main.gd DEMO_LATER_SAVE_NOTE is the reviewed English")


# ------------------------------------------------------ the full game

func _full_game_unchanged(a, pin: int) -> void:
	var root := "user://saves_test_demo_full_%d_%d" % [pin + 1, Time.get_ticks_usec()]
	var main = _boot(a, root)
	if main == null:
		return
	main._dismiss_title()
	_file_shift_one(main, String(((main.content.get("reports", []) as Array)[0] as Dictionary).get("id", "")))
	var card := _pump_to_card(main)
	var closing: Dictionary = main.content.get("chapter_end", {})
	var body := String(card.get("body", ""))
	var who := "full game (demo_forced %d)" % pin
	a.is_true(body.contains(main.tr(main.SHIFT_ONE_CODE_HINT)), "%s: shift one's card still says shift two is next" % who)
	a.is_true(body.contains(String(closing.get("continue_line", "##"))), "%s: ...and invites the next shift" % who)
	a.is_true(not body.contains(DEMO_END_EN), "%s: ...and has no demo line" % who)
	main.dialogue.dismiss()
	main._on_dialogue_dismissed()
	a.equals(String(main.content.get("id", "")), _chapter_ids[1], "%s: dismissing it moves on to shift two" % who)
	a.equals(String(main.progress.call("shift_one_code")), "", "%s: no shift-one code is kept in progress" % who)
	_cleanup(main)


# ------------------------------------------------------------- helpers

## Every action of shift one but the filing, the pillar, then the filing.
func _file_shift_one(main, hypothesis_id: String) -> void:
	for _pass in 24:
		var moved := false
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
			if String(action.get("id", "")) in main.chapter.applied_interactions:
				continue
			if String(action.get("id", "")) == "submit_report":
				continue
			if not main.interaction.conditions_met(action, main.chapter.flags):
				continue
			main.commit_interaction(InteractionResult.from_content(action))
			moved = true
			break
		if not moved:
			break
	main.commit_interaction(InteractionResult.from_content(main._find_interaction("submit_report")))
	main._record_pillar(hypothesis_id)
	main.saves.save_stable(main.make_snapshot())
	main._record_filed_shift(0)


func _commit_first(main) -> void:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if String(action.get("id", "")) == "submit_report":
			continue
		if main.interaction.conditions_met(action, main.chapter.flags):
			main.commit_interaction(InteractionResult.from_content(action))
			return


## Dismiss what is up until the shift's closing card shows.
func _pump_to_card(main) -> Dictionary:
	var title := String((main.content.get("chapter_end", {}) as Dictionary).get("title", ""))
	for _i in 40:
		if main.dialogue.visible and String(main.dialogue.speaker_label.text) == title:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return {"title": String(main.dialogue.speaker_label.text), "body": String(main.dialogue.body_label.text)}


func _key(code: int) -> InputEvent:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	return key


## sha256 of every file in the save folder, by name.
func _hashes(root: String) -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(root)):
		return out
	for f in DirAccess.get_files_at(root):
		out[f] = FileAccess.get_sha256(root + "/" + f)
	return out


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


## Off the tree, so a NEW GAME or R that would reload the scene does not.
func _detach(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)


func _shutdown(main) -> void:
	_detach(main)
	main.free()


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	_shutdown(main)
