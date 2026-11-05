extends SceneTree

## Store-page screenshots, taken from the running game rather than staged.
##
## A screenshot on a store page is a promise, so it has to come from the build
## that ships. This boots the real Main scene, drives it through real state -
## the same interaction calls the player's keypresses make - and saves the
## viewport at each moment worth showing.
##
## Run:  godot --path . --script res://tools/capture_screenshots.gd
## Out:  build/screenshots/*.png at the window size (1280x720), and two
##       extra shots in build/screenshots/extra/ (the HOW THE SHIFT RUNS page
##       and the Bay C lamp read) for review - not store shots:
##       tools/package_store_assets.py takes only the names it lists, from
##       build/screenshots/ itself.
##
## In another language: ... --script res://tools/capture_screenshots.gd -- --lang=vi
## takes the same shots with the interface and story in that language, into
## build/screenshots/lang/<code>/ (the store shots are never touched). The
## final choice is staged from its panel alone, in English.
##
## Not headless: the headless renderer draws nothing, so this opens a real
## window for a few seconds and closes itself.

const EndingResolver := preload("res://scripts/core/ending_resolver.gd")
const CapturePose := preload("res://tools/capture_pose.gd")

const OUT_DIR := "res://build/screenshots"
## Shots for the studio, not the store page (polish sprint).
const EXTRA_DIR := "res://build/screenshots/extra"
const SAVE_ROOT := "user://saves_screenshot_capture"

# Frames to let the engine settle before each capture. Rooms fade lights in and
# the dialogue panel sizes itself on the first frame it is visible.
const SETTLE_FRAMES := 30
# Settled, a shot still waits for the line on screen to finish typing: the
# briefing and Mara's alarm run three to four seconds at 300 chars/s with the
# punctuation holds, and a shot taken at frame 30 cut her off at "a hearin"
# (studio review, R3-04). Past this many more frames the shot is taken anyway
# and the error says so - a hung reveal must not hang the tool.
const REVEAL_CAP_FRAMES := 400
# The line whole, the shot still waits this many frames. The panel lights its
# continue mark at the top of a frame and only then types the last letters,
# so the first frame with nothing typing still has the mark dark, and the
# viewport saved then is a frame older still: 02_briefing and 04_shift_log
# went out with the line whole and no ENTER under it (R4 verify).
const MARK_FRAMES := 2

var _shots: Array = []
var _index := 0
var _settle := 0
## Frames since the line on screen finished typing.
var _quiet := 0
var _staged := false
var main
## A panel staged on its own (the final choice) outlives Main's teardown
## unless it is tracked; a leftover one covered every later shot.
var _staged_panel: Node
## The language the shots are taken in ("" = English, the store's), and
## where they go.
var _lang := ""
var _out_dir := OUT_DIR
var _extra_dir := EXTRA_DIR


func _initialize() -> void:
	# Parked in the screen's far corner with no focus: renders fully, stays out
	# of the way of whoever is working at this machine (founder's request).
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	var size := Vector2i.ZERO
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			if parts.size() == 2:
				size = Vector2i(int(parts[0]), int(parts[1]))
	if not _lang.is_empty():
		_out_dir = "res://build/screenshots/lang/%s" % _lang
		_extra_dir = _out_dir
	# Store pages ask for more than the 1280x720 window: Steam's screenshots
	# start at 1920x1080 (store assets page, read 01/11), three times 640x360.
	if size != Vector2i.ZERO:
		# A framed window may not outgrow the screen; a borderless one may.
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_size(size)
		_out_dir = "res://build/screenshots/%dx%d" % [size.x, size.y]
		_extra_dir = _out_dir
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_extra_dir))
	# A script main loop does not load the main scene, so the stretch settings
	# from project.godot are never applied and the game draws at 1:1 into the
	# top-left corner of the window. Apply them here.
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_shots = [
		{"name": "01_title", "step": "title"},
		# Shot once the room's sound caption has gone: taken as it faded, its
		# plate stood at half strength over the CARGO C sign (R4 verify).
		{"name": "02_briefing", "step": "briefing", "clear_caption": true},
		# Extra: the rule's own page, the one after the briefing (R4-08).
		{"name": "x1_shift_rules", "step": "shift_rules", "extra": true},
		{"name": "03_cargo_bay", "step": "room_at_seal"},
		{"name": "04_shift_log", "step": "first_clue"},
		{"name": "05_case_board", "step": "board_with_evidence"},
		{"name": "06_growth_ring", "step": "chapter_two_room"},
		{"name": "07_holding_row", "step": "chapter_three_room"},
		{"name": "08_final_choice", "step": "final_choice_panel"},
		# Shot once the klaxon's caption has gone: while a line is up the
		# caption plate sits above the box, right-aligned (R3-08), which in
		# this frame is exactly over the CAM 04 monitor's picture - the
		# empty-cradle still R3-03 drew. The HUD's alarm state and Mara's
		# words carry the alarm; the monitor is the shot's second subject.
		{"name": "10_mara_alarm", "step": "mara_alarm", "clear_caption": true},
		{"name": "11_shift_log_panel", "step": "shift_log_panel"},
		{"name": "12_report_panel", "step": "report_panel"},
		{"name": "13_settings", "step": "settings"},
		# Extra: the free read by the seal - CLEAR beside a cut seal. Last,
		# on a Main of its own, so no store shot carries its log line.
		{"name": "x2_seal_lamp", "step": "seal_lamp", "extra": true},
	]
	_boot("res://content/chapter_1.json")


func _process(_delta: float) -> bool:
	if _index >= _shots.size():
		_teardown()
		return true
	var shot: Dictionary = _shots[_index]
	if not _staged:
		_stage(String(shot["step"]))
		_staged = true
		_settle = 0
		_quiet = 0
		return false
	_settle += 1
	if _settle == SETTLE_FRAMES - 6:
		_snap_camera()
	if _settle < SETTLE_FRAMES:
		return false
	# Whole lines only: the typewriter runs at its own pace, and the continue
	# mark is given MARK_FRAMES to come out in its natural state once it is
	# done.
	if _dialogue_revealing():
		_quiet = 0
		if _settle < SETTLE_FRAMES + REVEAL_CAP_FRAMES:
			return false
		push_error("%s: the line was still typing after %d frames - capturing anyway"
			% [String(shot["name"]), REVEAL_CAP_FRAMES])
	elif _quiet < MARK_FRAMES:
		_quiet += 1
		return false
	# A shot that asks for it waits for the sound caption's clock (4 s and a
	# fade) as well, under the same cap: its plate covered a prop.
	if bool(shot.get("clear_caption", false)) and _caption_up():
		if _settle < SETTLE_FRAMES + REVEAL_CAP_FRAMES:
			return false
		push_error("%s: a caption still stood after %d frames - capturing anyway"
			% [String(shot["name"]), REVEAL_CAP_FRAMES])
	_capture(String(shot["name"]), _extra_dir if bool(shot.get("extra", false)) else _out_dir)
	_index += 1
	_staged = false
	return false


# --- staging ---------------------------------------------------------------

func _stage(step: String) -> void:
	match step:
		"title":
			pass
		"briefing":
			main._dismiss_title()
		"shift_rules":
			# One ENTER on the briefing: the time rule's page comes up under
			# its own title.
			_dismiss_dialogue()
			if main.dialogue == null or not main.dialogue.visible \
					or String(main.dialogue.speaker_label.text) != tr(String(main.TIME_RULE_TITLE)):
				push_error("x1_shift_rules: the HOW THE SHIFT RUNS page is not up")
		"room_at_seal":
			# What is left of the briefing pages, then the room.
			_drain_dialogue()
			_stand_at("seal_c17")
		"seal_lamp":
			# Read as a player reads it: at the lamp, E. Free - nothing spent.
			# The settings shot left its menu on the Main that goes here; a
			# tree left paused would hold the new one still.
			_teardown()
			paused = false
			_boot("res://content/chapter_1.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("seal_lamp")
			main.player.interaction_requested.emit("seal_lamp")
			if main.dialogue == null or not main.dialogue.visible:
				push_error("x2_seal_lamp: the lamp's read did not come up")
		"first_clue":
			_commit("seal_c17")
		"board_with_evidence":
			_drain_dialogue()
			for target in ["cargo_terminal", "mara", "surveillance_station", "cargo_terminal"]:
				_commit(target)
				_drain_dialogue()
			if main.board_ui == null:
				return
			main.board_ui.show()
			# Build a case worth looking at. An empty board is an honest picture
			# of second zero and a useless picture of the game. Evidence in
			# ACTOR, not Mara: the tabs price what the gate counts (R3-01), and
			# the store's board has to be truthfully green.
			_place("actor", "command_access")
			_place("sequence", "time_2314")
			_place("sequence", "seal_marks")
			_place("motive", "command_access")
			_add_relation(0)
			# Leave the longest clue in the readout, since that is the panel the
			# player spends the chapter in.
			_focus_card("actor", "manifest_override")
			main._sync_player_controls()
		"final_choice_panel":
			# The store's fifth screenshot: the locked door, configured the way a
			# run with one wrong conclusion produces it. Staged from the panel
			# alone - driving a full 40-minute run for one still is theatre.
			_teardown()
			var resolver = EndingResolver.new()
			resolver.load_content()
			var panel = load("res://scenes/ui/final_choice.tscn").instantiate()
			root.add_child(panel)
			_staged_panel = panel
			var flawed := [
				{"is_canonical": true}, {"is_canonical": false}, {"is_canonical": true},
			]
			panel.configure(resolver.prompt(), resolver.choices(flawed))
			panel.index = 3
			panel.open()
		"mara_alarm":
			# Played, not staged: three real commits trip the alarm threshold,
			# and the game queues Mara behind the third commit's log line.
			_teardown()
			_boot("res://content/chapter_1.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("mara")
			for target in ["seal_c17", "cargo_terminal", "mara"]:
				_commit(target)
				if target != "mara":
					_drain_dialogue()
			_dismiss_dialogue()
		"shift_log_panel":
			# The log after the alarm: the recorded briefing, the finds, Mara.
			_drain_dialogue()
			main.shift_log.configure(String(main.content.get("title", "")), main._transcript, main._log_headings())
			main.shift_log.open()
			# As the L key does: the HUD steps out from under the log.
			main._sync_player_controls()
		"report_panel":
			main.shift_log.close()
			# Through Main's own door - the board's FILE - so the review warning
			# and the readiness bar come with it, as they do for a player. The
			# report opens with nothing chosen (R3-01); one DOWN, the first key
			# a player presses at a column, puts a card in focus.
			main._open_report()
			if main.report_ui != null:
				main.report_ui._unhandled_input(_action("ui_down"))
			main._sync_player_controls()
		"settings":
			# The pause menu on its DISPLAY row, whose note tells FILL from CRISP.
			if main.report_ui != null:
				main.report_ui.hide()
			main._sync_player_controls()
			main.pause_menu.open(false)
			for index in main.pause_menu._rows.size():
				if String(main.pause_menu._rows[index].get("kind", "")) == "display":
					main.pause_menu.selected = index
			main.pause_menu._refresh()
		"chapter_two_room":
			_teardown()
			_boot("res://content/chapter_2.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("dosing_manifold")
		"chapter_three_room":
			_teardown()
			_boot("res://content/chapter_3.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("cell_seven")


func _boot(chapter_path: String) -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	if _lang.is_empty():
		main.configure_for_test(SAVE_ROOT)
	else:
		# A settings file of its own, so the store run never inherits a
		# language; saved before boot, which reads it.
		main.configure_for_test("%s_%s" % [SAVE_ROOT, _lang])
		main.settings.set_language(_lang)
		main.settings.save_settings()
		if main.settings.language() != _lang:
			push_error("--lang=%s is not a language the game knows" % _lang)
	main.chapter_cards = false
	# Pin the chapter: a non-empty list stops _load_chapter_list from replacing
	# it, and a cleared save stops _resume_chapter_from_save from overriding it.
	main.saves.clear_saves()
	var pinned: Array[String] = [chapter_path]
	main.chapter_paths = pinned
	main.chapter_path = chapter_path
	root.add_child(main)
	if main.content.is_empty():
		main.boot()


func _teardown() -> void:
	if _staged_panel != null:
		if _staged_panel.get_parent() == root:
			root.remove_child(_staged_panel)
		_staged_panel.free()
		_staged_panel = null
	if main == null:
		return
	if main.saves != null:
		main.saves.clear_saves()
	if main.get_parent() == root:
		root.remove_child(main)
	main.free()
	main = null


# --- driving the game the way a player does --------------------------------

func _commit(target_id: String) -> void:
	if not main.interaction.request_target(target_id, main.chapter.flags):
		print("SKIP %s - not available" % target_id)
		return
	# A player answers the confirmation prompt: the panel dismisses itself and
	# emits `confirmed`, and Main does everything else from there. Calling
	# interaction.confirm() directly instead skips the shift-log line the commit
	# is supposed to produce, which is the whole point of the screenshot.
	if main.dialogue != null:
		main.dialogue.dismiss()
		main.dialogue.confirmed.emit()


## The board is driven by its own focus/option indices rather than by synthetic
## key events, which the polled input path does not see from a script main loop.
func _place(slot: String, node_id: String) -> void:
	if not _focus_card(slot, node_id):
		return
	main.board_ui._accept_current()


func _focus_card(slot: String, node_id: String) -> bool:
	var focus: int = main.board_ui.focus_order.find(slot)
	if focus < 0:
		print("BOARD no slot %s" % slot)
		return false
	main.board_ui.focus_index = focus
	# The tab's own list: only what the slot takes is on offer (R3-01).
	var available: Array = main.board_ui._offered_nodes(slot) \
		if main.board_ui.has_method("_offered_nodes") else main.board_ui._available_nodes()
	var index: int = available.find(node_id)
	if index < 0:
		print("BOARD %s not available for %s" % [node_id, slot])
		return false
	main.board_ui.option_index = index
	main.board_ui._refresh()
	return true


func _add_relation(index: int) -> void:
	var focus: int = main.board_ui.focus_order.find("relations")
	if focus < 0:
		return
	main.board_ui.focus_index = focus
	main.board_ui.option_index = index
	main.board_ui._accept_current()


## A key as the player presses it, sent down the panel's own input path. An
## action event, not a keycode: the open guards let those through (6b-2).
func _action(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _dismiss_dialogue() -> void:
	if main.dialogue != null and main.dialogue.visible:
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _drain_dialogue() -> void:
	for _step in 8:
		if main.dialogue == null or not main.dialogue.visible:
			return
		_dismiss_dialogue()


## Put the player where a player who walked there would be, so the room shot
## shows the interaction prompt rather than an empty aisle.
func _stand_at(target_id: String) -> void:
	if main.player == null or main.room == null or main.room.get_child_count() == 0:
		return
	var anchors: Node = main.room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		return
	for anchor in anchors.get_children():
		if not anchor.has_meta("target_id"):
			continue
		if String(anchor.get_meta("target_id")) != target_id:
			continue
		# Beside one of the cast, level with them and facing them (studio
		# review, BUG-01); in front of anything else.
		var at := (anchor as Node2D).global_position + Vector2(0, 14)
		var cast := CapturePose.cast_at(main.room.get_child(0), anchor as Node2D)
		if cast != null:
			var pose := CapturePose.beside(main.player, anchor as Node2D, cast)
			if not pose.is_empty():
				at = pose["position"]
				main.player.set("_facing", String(pose["face"]))
				main.player.set("_home_facing", String(pose["face"]))
		main.player.global_position = at
		if CapturePose.blocked(main.room.get_child(0), main.player, at):
			print("STAND %s: the player stands inside something solid" % target_id)
		print("STAND %s at %s" % [target_id, str(main.player.global_position)])
		return
	print("STAND %s - no anchor found" % target_id)


# --- capture ---------------------------------------------------------------

## The room camera eases after the player; a shot staged by teleport would
## catch it mid-glide. Snap it a few frames before the capture.
func _snap_camera() -> void:
	if main == null or not is_instance_valid(main) or main.player == null:
		return
	if not is_instance_valid(main.player) or main.player.get_parent() == null:
		return
	var camera: Node = main.player.get_parent().get_node_or_null("Camera2D")
	if camera != null and camera.has_method("snap_to_target"):
		camera.snap_to_target()


## True while a line is still typing out in the booted Main. False with no
## Main up - the final choice is staged from its panel alone.
func _dialogue_revealing() -> bool:
	if main == null or not is_instance_valid(main) or main.dialogue == null:
		return false
	return bool(main.dialogue.is_revealing())


## True while a sound caption stands on the booted Main's HUD: its label has
## words and has not faded (hud.show_caption holds it 4 s, then 0.8 s out).
func _caption_up() -> bool:
	if main == null or not is_instance_valid(main) or main.hud == null:
		return false
	if not ("caption_label" in main.hud):
		return false
	var label := main.hud.caption_label as Label
	if label == null or not label.visible or label.text.is_empty():
		return false
	return label.modulate.a > 0.0


func _capture(name: String, dir: String) -> void:
	# A screenshot on a store page is a promise, and a line cut at "hearin"
	# breaks it: the shot must never catch the typewriter.
	if _dialogue_revealing():
		push_error("%s captured while the dialogue was still typing" % name)
	var texture := root.get_texture()
	if texture == null:
		push_error("no viewport texture for %s" % name)
		return
	var image := texture.get_image()
	if image == null:
		push_error("no image for %s" % name)
		return
	var path := "%s/%s.png" % [dir, name]
	var error := image.save_png(path)
	if error != OK:
		push_error("could not save %s: %d" % [path, error])
		return
	print("SHOT %s %dx%d" % [path, image.get_width(), image.get_height()])
