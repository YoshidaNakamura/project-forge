extends SceneTree

## T30: the board prototype (board_play_v2) in five pictures, for a person to
## judge by eye. Shift one, its work done, part of the case pinned - one card
## where it counts, one where it does not - and then: the slot tabs as pins;
## the link picker at its verb; the stamp with the true links locked (HOLDS)
## beside unchecked ones; a fifth unchecked link refused; FILE;
## the report refusing the true conclusion with a count.
##
## Run:  godot --path . --script res://tools/capture_board_v2.gd [-- --lang=vi]
## Out:  build/board_v2_shots/<lang>/NN_<name>.png (1280x720 window)

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const SETTLE := 20

var main
var _stage := 0
var _wait := 0
var _lang := "en"
var _out := ""
var _index := 0


func _initialize() -> void:
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	SettingsService.board_v2_forced = 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
	_out = "res://build/board_v2_shots/%s" % _lang
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	main.configure_for_test("user://saves_board_v2_shots_%s" % _lang)
	main.settings.set_language(_lang)
	main.settings.save_settings()
	main.saves.clear_saves()
	root.add_child(main)
	if main.content.is_empty():
		main.boot()


func _process(_delta: float) -> bool:
	_wait += 1
	if _wait < SETTLE:
		return false
	_wait = 0
	var board_ui = main.board_ui
	match _stage:
		0:
			main._dismiss_title()
		1:
			if main.dialogue != null and main.dialogue.visible:
				main.dialogue.dismiss()
				main._on_dialogue_dismissed()
				return false
			if not main._dialogue_queue.is_empty():
				main._on_dialogue_dismissed()
				return false
			# The shift's title card goes on its own clock: let it.
			_wait = -SETTLE * 8
			_stage = 10
			return false
		10:
			if main.dialogue != null and main.dialogue.visible:
				main.dialogue.dismiss()
				main._on_dialogue_dismissed()
				return false
			_stage = 1
			_work_the_shift()
			main.board.place_node("actor", "command_access")
			main.board.place_node("sequence", "manifest_override")
			board_ui.show()
			board_ui.focus_tab("sequence")
		2:
			_shot("pins_not_green")
			board_ui.focus_tab("relations")
			board_ui.link_from = "mara"
			board_ui.link_step = 1
			board_ui.option_index = maxi(0, board_ui.link_verbs().find("authorized"))
			board_ui._refresh()
		3:
			_shot("link_picker_verb")
			board_ui._reset_link()
			main.board.add_relation("mara", "authorized", "bay_c")
			for relation in (main.content.get("board", {}).get("allowed_relations", []) as Array).slice(0, 3):
				var r: Dictionary = relation
				main.board.add_relation(String(r["from"]), String(r["relation"]), String(r["to"]))
			board_ui.option_index = 0
			board_ui._refresh()
		4:
			_shot("links_hold_locked")
			# Four unchecked links, then a fifth tried: refused, with its line.
			main.board.add_relation("seal_marks", "contradicts", "mara")
			main.board.add_relation("bay_c", "supports", "mara")
			board_ui.option_index = 0
			board_ui._accept_current()
			board_ui._refresh()
			_stage = 12
		13:
			_shot("four_unchecked_at_most")
			board_ui.focus_tab("report")
			_stage = 4
		5:
			_shot("file_pane")
			board_ui.hide()
			main._open_report()
		6:
			if Time.get_ticks_msec() - int(main.report_ui.get("_opened_msec")) < int(main.report_ui.OPEN_GUARD_MS) + 50:
				return false
			var ids: Array = main.report_ui.hypothesis_ids()
			for _step in ids.find(_canonical()) + 1:
				var event := InputEventKey.new()
				event.keycode = KEY_DOWN
				event.pressed = true
				Input.parse_input_event(event)
				var up := InputEventKey.new()
				up.keycode = KEY_DOWN
				Input.parse_input_event(up)
		7:
			_shot("refusal_count_only")
			print("BOARD_V2_SHOTS %s: %d shots in %s" % [_lang, _index, ProjectSettings.globalize_path(_out)])
			return true
	_stage += 1
	return false


func _shot(name: String) -> void:
	var image := root.get_texture().get_image()
	_index += 1
	image.save_png("%s/%02d_%s.png" % [_out, _index, name])


func _canonical() -> String:
	for entry in main.content.get("reports", []):
		if bool((entry as Dictionary).get("is_canonical", false)):
			return String((entry as Dictionary).get("id", ""))
	return ""


func _work_the_shift() -> void:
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
			return
