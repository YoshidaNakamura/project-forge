extends RefCounted

## Batch 77, a TRIAL behind a switch (SettingsService.opening_trial()): a fresh
## shift one opens on three short lines - who you are, where you are, the first
## thing to do - instead of the chapter card, the recorded briefing and the rule
## page; one key skips it; and the first-step line then stays until the first
## COMMIT. Two real players asked for the two halves: "what do I have to do
## now?" (30/11) and "you use too many words" (20/11).
##
## Written from the brief (lo77/t1/TASK.md) before the code. With the switch
## off nothing changes: the rest of the suite is the test of that, and one
## case here.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]
const SCENE := "res://scripts/ui/opening_scene.gd"
const MAX_WORDS := 30
const MAX_SECONDS := 20.0

## Loaded, not preloaded, and called by name: this file must parse before the
## switch exists.
var _S = load("res://scripts/app/settings_service.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var source := String(_S.source_code)
	var there := source.contains("static func opening_trial") and source.contains("static var opening_forced")
	a.is_true(there, "SettingsService has the opening switch (opening_forced, opening_trial())")
	if not there:
		return
	_test_the_switch(a)
	_test_off_is_today(a)
	_test_three_lines_thirty_words(a)
	_test_the_scene_replaces_card_briefing_and_rule(a)
	_test_it_runs_out_in_under_twenty_seconds(a)
	_test_one_key_skips_it(a)
	_test_other_keys_do_not_skip(a)
	_test_the_scene_alone(a)
	_test_the_line_stays_until_the_first_commit(a)
	_test_not_for_a_finished_run_or_a_later_shift(a)
	_test_the_record_keeps_the_briefing(a)
	_test_the_keys_are_still_shown_with_the_line(a)
	_pin(-1)


func _on() -> bool:
	return bool(_S.call("opening_trial"))


func _pin(value: int) -> void:
	_S.set("opening_forced", value)


func _test_the_switch(a) -> void:
	_pin(1)
	a.is_true(_on(), "Forced on, the switch is on")
	_pin(0)
	a.is_true(not _on(), "Forced off, the switch is off")
	_pin(-1)
	a.equals(_on(), OS.has_feature("opening_trial"),
		"Not forced, the switch follows the opening_trial feature")


func _test_off_is_today(a) -> void:
	_pin(0)
	var main = _fresh(a, "off")
	if main == null:
		return
	a.is_true(main.dialogue.visible, "Switch off: the recorded briefing is up as today")
	if main.has_method("opening_up"):
		a.is_true(not main.opening_up(), "Switch off: no opening scene")
	_read_every_line(main)
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), "", "Switch off: no standing first-step line")
	_cleanup(main)


func _test_three_lines_thirty_words(a) -> void:
	_pin(1)
	var main = _fresh(a, "words")
	if main == null:
		return
	if not _has(a, main, "opening_lines"):
		_cleanup(main)
		return
	var lines: Array = main.opening_lines()
	a.equals(lines.size(), 4, "The opening has four lines (batch 85: the goal line is third)")
	var words := 0
	for line in lines:
		a.is_true(not String(line).strip_edges().is_empty(), "No opening line is empty ('%s')" % line)
		words += String(line).split(" ", false).size()
	a.is_true(words > 0 and words <= MAX_WORDS, "The four lines are at most %d words (%d)" % [MAX_WORDS, words])
	if lines.size() == 4:
		a.equals(String(lines[0]), "You check the cargo at night.", "Line 1 says who the player is, in the trial words (09/12)")
		a.equals(String(lines[1]), "Walk with arrow keys or WASD.", "Line 2 says which keys walk, in the trial words (09/12; T16: both key sets)")
		var seal := String(main._anchor_name("seal_c17"))
		a.is_true(not seal.is_empty() and String(lines[3]).contains(seal),
			"Line 4 names the first step's fitting ('%s' in '%s')" % [seal, lines[3]])
		a.is_true(String(lines[3]).contains("E"), "...and the key to press")
		var was: bool = InputGlyphs.pad
		InputGlyphs.pad = true
		var on_pad := String(main.opening_lines()[3])
		InputGlyphs.pad = was
		a.is_true(on_pad.ends_with(InputGlyphs.PAD_NAMES["E"]), "On a pad line 4 names the pad's button ('%s')" % on_pad)
	_cleanup(main)


func _test_the_scene_replaces_card_briefing_and_rule(a) -> void:
	_pin(1)
	var main = _fresh(a, "replaces")
	if main == null:
		return
	if not _has(a, main, "opening_up"):
		_cleanup(main)
		return
	a.is_true(main.opening_up(), "A fresh shift one opens on the opening scene")
	a.is_true(main.opening != null and is_instance_valid(main.opening), "Main holds the scene")
	a.is_true(not main.dialogue.visible, "The recorded briefing is not shown")
	a.is_true(main._dialogue_queue.is_empty(), "The rule page is not queued")
	a.is_true(not main._chapter_card_up, "No chapter card is up")
	a.is_true(main._is_modal_ui_open(), "The scene holds the player still")
	if main.player != null and "controls_enabled" in main.player:
		main._sync_player_controls()
		a.is_true(not main.player.controls_enabled, "The player cannot walk under it")
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), "", "The standing line waits for the scene to end")
	_cleanup(main)


func _test_it_runs_out_in_under_twenty_seconds(a) -> void:
	_pin(1)
	var main = _fresh(a, "runs_out")
	if main == null:
		return
	if not _has(a, main, "opening_up") or not main.opening_up():
		_cleanup(main)
		return
	var scene = main.opening
	var total := float(scene.total_seconds())
	a.is_true(total > 0.0 and total < MAX_SECONDS, "The whole scene is under %d seconds (%.1f)" % [int(MAX_SECONDS), total])
	scene.step(total * 0.5)
	a.is_true(main.opening_up(), "Half way through it is still up")
	scene.step(total)
	a.is_true(not main.opening_up(), "Past its time it is over, with no key pressed")
	a.is_true(not main._is_modal_ui_open(), "...and nothing holds the player")
	if main.player != null and "controls_enabled" in main.player:
		a.is_true(main.player.controls_enabled, "The player can walk")
	a.is_true(not main.dialogue.visible, "No briefing comes up after it")
	var lines: Array = main.opening_lines()
	a.equals(String(main.hud.target_hint.text), String(lines[3]), "The first-step line stands as soon as it ends")
	_cleanup(main)


func _test_one_key_skips_it(a) -> void:
	for action in ["ui_accept", "ui_cancel"]:
		_pin(1)
		var main = _fresh(a, "skip_%s" % action)
		if main == null:
			return
		if not _has(a, main, "opening_up") or not main.opening_up():
			_cleanup(main)
			continue
		var press := InputEventAction.new()
		press.action = action
		press.pressed = true
		main.opening._unhandled_input(press)
		a.is_true(not main.opening_up(), "One press of %s ends the scene" % action)
		a.equals(String(main.hud.target_hint.text), String(main.opening_lines()[3]),
			"After a skip the first-step line stands (%s)" % action)
		_cleanup(main)
	_pin(1)
	var again = _fresh(a, "skip_method")
	if again == null:
		return
	if _has(a, again, "skip_opening"):
		again.skip_opening()
		a.is_true(not again.opening_up(), "skip_opening() ends the scene")
		again.skip_opening()
		a.is_true(not again.opening_up(), "skip_opening() with no scene up does nothing")
	_cleanup(again)


func _test_other_keys_do_not_skip(a) -> void:
	_pin(1)
	var main = _fresh(a, "other_keys")
	if main == null:
		return
	if not _has(a, main, "opening_up") or not main.opening_up():
		_cleanup(main)
		return
	var key := InputEventKey.new()
	key.keycode = KEY_L
	key.physical_keycode = KEY_L
	key.pressed = true
	main.opening._unhandled_input(key)
	a.is_true(main.opening_up(), "A key that is not a skip key leaves the scene up")
	a.is_true(main.shift_log == null or not main.shift_log.visible, "...and opens nothing under it")
	_cleanup(main)


## The scene by itself, off the tree: its clock and its signals.
func _test_the_scene_alone(a) -> void:
	if not ResourceLoader.exists(SCENE):
		a.is_true(false, "scripts/ui/opening_scene.gd exists")
		return
	var script = load(SCENE)
	var scene = script.new()
	for name in ["present", "step", "skip", "is_over", "total_seconds", "skip_hint_text"]:
		a.is_true(scene.has_method(name), "The scene has %s()" % name)
	if not (scene.has_method("present") and scene.has_method("step") and scene.has_signal("finished") and scene.has_signal("line_shown")):
		a.is_true(false, "The scene has present(), step() and its two signals")
		scene.free()
		return
	var shown: Array = []
	var ended: Array = []
	scene.line_shown.connect(func(i): shown.append(i))
	scene.finished.connect(func(): ended.append(1))
	var lines: Array[String] = ["one", "two", "three"]
	scene.present(lines)
	a.equals(shown, [0], "present() shows the first line at once")
	a.equals(float(scene.total_seconds()), float(script.LINE_SECONDS) * 3.0, "Three lines take three line-times")
	a.is_true(float(scene.total_seconds()) < MAX_SECONDS, "...which is under %d seconds" % int(MAX_SECONDS))
	scene.step(float(script.LINE_SECONDS) + 0.01)
	a.equals(shown, [0, 1], "After one line-time the second line is up")
	a.is_true(not scene.is_over(), "...and the scene goes on")
	a.is_true(not String(scene.skip_hint_text()).is_empty(), "A skip hint is shown ('%s')" % scene.skip_hint_text())
	scene.step(100.0)
	a.equals(shown, [0, 1, 2], "One long step still brings up every line once, in order")
	a.is_true(scene.is_over(), "Past its time the scene is over")
	a.equals(ended.size(), 1, "finished is emitted once")
	scene.step(100.0)
	scene.skip()
	a.equals(ended.size(), 1, "...and never again")
	scene.free()

	var second = script.new()
	var ended2: Array = []
	second.finished.connect(func(): ended2.append(1))
	second.present(lines)
	second.skip()
	a.is_true(second.is_over(), "skip() ends it")
	second.skip()
	a.equals(ended2.size(), 1, "finished once on a skip too")
	second.free()


func _test_the_line_stays_until_the_first_commit(a) -> void:
	_pin(1)
	var main = _fresh(a, "stays")
	if main == null:
		return
	if not _has(a, main, "skip_opening"):
		_cleanup(main)
		return
	main.skip_opening()
	var line := String(main.opening_lines()[3])
	a.equals(String(main.hud.target_hint.text), line, "The first-step line is up after the opening")
	# No timer: long after today's six seconds it is still there.
	main._first_step_hint_until = Time.get_ticks_msec() - 60000
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), line, "It does not run out")
	main._on_player_focus_changed("seal_c17")
	a.is_true(String(main.hud.target_hint.text).begins_with("E · "),
		"At a fitting the fitting's own line stands ('%s')" % main.hud.target_hint.text)
	main._on_player_focus_changed("")
	a.equals(String(main.hud.target_hint.text), line, "Away from it the first-step line is back")
	main.dialogue.present("MARA", "Not now.")
	main._sync_player_controls()
	a.equals(String(main.hud.target_hint.text), "", "Under a panel it is not shown")
	main.dialogue.dismiss()
	main._on_dialogue_dismissed()
	main._sync_player_controls()
	a.equals(String(main.hud.target_hint.text), line, "The panel gone, it is back")
	var was: bool = InputGlyphs.pad
	InputGlyphs.pad = true
	main._refresh_target_prompt()
	var on_pad := String(main.hud.target_hint.text)
	InputGlyphs.pad = was
	a.is_true(on_pad.ends_with(InputGlyphs.PAD_NAMES["E"]), "A pad picked up later is named in the line ('%s')" % on_pad)
	main._refresh_target_prompt()
	_commit_first_action(main)
	_read_every_line(main)
	main._on_player_focus_changed("")
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), "", "After the first COMMIT the line is gone")
	_cleanup(main)


func _test_not_for_a_finished_run_or_a_later_shift(a) -> void:
	_pin(1)
	var main = _boot(a, "finished")
	if main == null:
		return
	main.progress.record_ending("accept_command", [])
	main._dismiss_title()
	if main.has_method("opening_up"):
		a.is_true(not main.opening_up(), "A player who has finished a run gets no opening scene")
	a.is_true(main.dialogue.visible, "...they get the briefing as today")
	_read_every_line(main)
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), "", "...and no standing line")
	_cleanup(main)


func _test_the_record_keeps_the_briefing(a) -> void:
	_pin(1)
	var main = _fresh(a, "record")
	if main == null:
		return
	a.equals(main._transcript.size(), 2, "The briefing and the rule are on the record (%d lines)" % main._transcript.size())
	if main._transcript.size() == 2:
		var briefing: Dictionary = main.content.get("briefing", {})
		a.equals(String((main._transcript[0] as Dictionary).get("body", "")), String(briefing.get("text", "")),
			"The record's first line is the recorded briefing")
	_cleanup(main)


## Seen on the first build of the trial (30/11): the standing line took the
## place of the first shift's key strip, so a new player was never shown
## "W A S D move". With the switch on the line sits above the strip.
func _test_the_keys_are_still_shown_with_the_line(a) -> void:
	_pin(0)
	var off = _fresh(a, "keys_off")
	if off == null:
		return
	a.is_true("hint_above_controls" in off.hud, "The HUD can put the hint above the key strip")
	if not "hint_above_controls" in off.hud:
		_cleanup(off)
		return
	_read_every_line(off)
	off._refresh_target_prompt()
	a.is_true(not off.hud.hint_above_controls, "Switch off: the HUD is as today")
	_cleanup(off)
	_pin(1)
	var main = _fresh(a, "keys_on")
	if main == null:
		return
	main.skip_opening()
	main.hud.show_controls(25.0)
	main._refresh_target_prompt()
	a.is_true(main.hud.hint_above_controls, "Switch on: the hint goes above the key strip")
	var canvas = main.hud.get_node_or_null("HudCanvas")
	a.is_true(canvas != null, "The HUD has its canvas")
	if canvas != null:
		a.is_true(canvas.has_method("lower_band_shows_both"), "The canvas can say whether it draws both")
		if canvas.has_method("lower_band_shows_both"):
			a.is_true(canvas.lower_band_shows_both(), "The line and the key strip are both drawn")
		var chip: Rect2 = canvas.prompt_chip_rect()
		var strip: Rect2 = canvas.controls_strip_rect()
		a.is_true(chip.has_area() and strip.has_area(), "Both plates have a place (%s, %s)" % [chip, strip])
		a.is_true(not chip.intersects(strip), "The line does not sit on the key strip (%s, %s)" % [chip, strip])
		a.is_true(chip.end.y <= strip.position.y, "The line is above the strip")
		a.is_true(chip.position.y >= 0.0 and strip.end.y <= 360.0, "Both are on the 640x360 screen")
		main.hud.target_hint.text = ""
		a.is_true(not canvas.lower_band_shows_both(), "With no line, only the strip")
	_cleanup(main)


func _has(a, main, method: String) -> bool:
	var ok: bool = main.has_method(method)
	a.is_true(ok, "Main has %s()" % method)
	return ok


## A fresh run with the title dismissed: where the opening or the briefing is up.
func _fresh(a, tag: String):
	var main = _boot(a, tag)
	if main == null:
		return null
	main._dismiss_title()
	return main


func _boot(a, tag: String):
	var save_root := "user://saves_test_lo77_%s_%d" % [tag, Time.get_ticks_usec()]
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _read_every_line(main) -> void:
	for _i in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _commit_first_action(main) -> void:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if not bool(action.get("advances_time", false)):
			continue
		if not main.interaction.conditions_met(action, main.chapter.flags):
			continue
		main.commit_interaction(InteractionResult.from_content(action))
		return


func _cleanup(main) -> void:
	_pin(-1)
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
