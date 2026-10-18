extends SceneTree

## A cut-ready Movie Maker capture of the real game.  Unlike the GIF capture,
## this writes no images itself: --write-movie records each rendered frame at
## the requested fixed frame rate.  The printed ranges and shots.json let the
## editor discard the deliberate boot/teardown frames between beats.
##
## Run:
##   godot --path . --audio-driver Dummy --write-movie build/trailer_video/raw.avi \
##     --fixed-fps 30 --script res://tools/capture_trailer_video.gd

const EndingResolver := preload("res://scripts/core/ending_resolver.gd")
const CapturePose := preload("res://tools/capture_pose.gd")

const OUT_DIR := "res://build/trailer_video"
const SAVE_ROOT := "user://saves_trailer_video"
const FPS := 30
const WALK_FROM := Vector2(240, 138)

## The named ranges total 1,050 frames (35 seconds).  The intervening setup
## frames are intentionally not included: Movie Maker records them too, and
## the editor cuts by the emitted ranges.
const SHOTS := [
	{"name": "bay_walk", "step": "bay_walk", "frames": 6 * FPS},
	{"name": "lamp_read", "step": "lamp_read", "frames": 4 * FPS},
	{"name": "board", "step": "board", "frames": 5 * FPS},
	{"name": "mara_alarm", "step": "mara_alarm", "frames": 5 * FPS},
	{"name": "growth_ring", "step": "growth_ring", "frames": 5 * FPS},
	{"name": "holding_row", "step": "holding_row", "frames": 5 * FPS},
	{"name": "final_choice", "step": "final_choice", "frames": 5 * FPS},
]

var main
var _staged_panel: Node
var _frame := 0
var _shot_index := 0
var _active := false
var _start_frame := 0
var _written_shots: Array[Dictionary] = []


func _initialize() -> void:
	# Render fully without stealing the integrator's keyboard or screen space.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))


func _process(_delta: float) -> bool:
	# Movie Maker advances exactly one rendered frame per main-loop iteration.
	_frame += 1
	if _active:
		var local_frame := _frame - _start_frame
		if local_frame >= int(SHOTS[_shot_index]["frames"]):
			_finish_shot()
			return false
		_drive_shot(String(SHOTS[_shot_index]["step"]), local_frame)
		return false
	if _shot_index >= SHOTS.size():
		_finish_capture()
		return true
	_stage(String(SHOTS[_shot_index]["step"]))
	_start_frame = _frame
	_active = true
	_drive_shot(String(SHOTS[_shot_index]["step"]), 0)
	return false


# --- staging ---------------------------------------------------------------

func _stage(step: String) -> void:
	match step:
		"bay_walk":
			_boot("res://content/chapter_1.json")
			main._dismiss_title()
			_drain_dialogue()
			main.player.global_position = WALK_FROM
			_snap_camera()
		"lamp_read":
			_boot("res://content/chapter_1.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("seal_lamp")
			main.player.interaction_requested.emit("seal_lamp")
			if main.dialogue == null or not main.dialogue.visible:
				push_error("lamp_read: the seal lamp read did not open")
		"board":
			_boot("res://content/chapter_1.json")
			main._dismiss_title()
			_drain_dialogue()
			# A fresh boot: the seal comes first, as it does in play (the
			# screenshot tool's board follows a stage that already logged it).
			for target in ["seal_c17", "cargo_terminal", "mara", "surveillance_station", "cargo_terminal"]:
				_commit(target)
				_drain_dialogue()
			main.board_ui.show()
			_place("actor", "command_access")
			_place("sequence", "time_2314")
			_place("sequence", "seal_marks")
			_place("motive", "command_access")
			_add_relation(0)
			_focus_card("actor", "manifest_override")
			main._sync_player_controls()
		"mara_alarm":
			_boot("res://content/chapter_1.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("mara")
			for target in ["seal_c17", "cargo_terminal", "mara"]:
				_commit(target)
				if target != "mara":
					_drain_dialogue()
			_dismiss_dialogue()
		"growth_ring":
			_boot("res://content/chapter_2.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("dosing_manifold")
		"holding_row":
			_boot("res://content/chapter_3.json")
			main._dismiss_title()
			_drain_dialogue()
			_stand_at("cell_seven")
		"final_choice":
			var resolver = EndingResolver.new()
			resolver.load_content()
			var panel = load("res://scenes/ui/final_choice.tscn").instantiate()
			root.add_child(panel)
			_staged_panel = panel
			var flawed := [
				{"is_canonical": true}, {"is_canonical": false}, {"is_canonical": true},
			]
			panel.configure(resolver.prompt(), resolver.choices(flawed))
			panel.open()


func _boot(chapter_path: String) -> void:
	_teardown()
	paused = false
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	main.configure_for_test(SAVE_ROOT)
	main.chapter_cards = false
	main.saves.clear_saves()
	var pinned: Array[String] = [chapter_path]
	main.chapter_paths = pinned
	main.chapter_path = chapter_path
	root.add_child(main)
	if main.content.is_empty():
		main.boot()


func _teardown() -> void:
	_release_movement()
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


# --- scripted player and UI input -----------------------------------------

func _drive_shot(step: String, frame_in_shot: int) -> void:
	match step:
		"bay_walk":
			# Same left/up/release sequence as capture_trailer.gd, then the real
			# confirmation path so the evidence card and log animate naturally.
			if frame_in_shot == 18:
				Input.action_press("move_left")
			elif frame_in_shot == 78:
				Input.action_release("move_left")
				Input.action_press("move_up")
			elif frame_in_shot == 87:
				Input.action_release("move_up")
			elif frame_in_shot == 120:
				_commit("seal_c17")
		"board":
			if frame_in_shot == 45:
				main.board_ui._unhandled_input(_action("ui_down"))
			elif frame_in_shot == 105:
				main.board_ui._unhandled_input(_action("ui_up"))
		"growth_ring":
			if frame_in_shot == 20:
				Input.action_press("move_left")
			elif frame_in_shot == 90:
				Input.action_release("move_left")
				Input.action_press("move_down")
			elif frame_in_shot == 130:
				Input.action_release("move_down")
		"holding_row":
			if frame_in_shot == 18:
				Input.action_press("move_left")
			elif frame_in_shot == 100:
				Input.action_release("move_left")
		"final_choice":
			# Four presses visit every card and leave the locked fourth selected.
			if frame_in_shot in [30, 60, 90]:
				_staged_panel._unhandled_input(_action("ui_right"))


func _release_movement() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)


func _action(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _commit(target_id: String) -> void:
	if not main.interaction.request_target(target_id, main.chapter.flags):
		push_error("TRAILER %s was not available" % target_id)
		return
	if main.dialogue != null:
		main.dialogue.dismiss()
		main.dialogue.confirmed.emit()


func _dismiss_dialogue() -> void:
	if main.dialogue != null and main.dialogue.visible:
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _drain_dialogue() -> void:
	for _step in 8:
		if main.dialogue == null or not main.dialogue.visible:
			return
		_dismiss_dialogue()


func _place(slot: String, node_id: String) -> void:
	if _focus_card(slot, node_id):
		main.board_ui._accept_current()


func _focus_card(slot: String, node_id: String) -> bool:
	var focus: int = main.board_ui.focus_order.find(slot)
	if focus < 0:
		push_error("board: no %s slot" % slot)
		return false
	main.board_ui.focus_index = focus
	var available: Array = main.board_ui._offered_nodes(slot)
	var index: int = available.find(node_id)
	if index < 0:
		push_error("board: %s is unavailable for %s" % [node_id, slot])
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


func _stand_at(target_id: String) -> void:
	if main.player == null or main.room == null or main.room.get_child_count() == 0:
		return
	var anchors: Node = main.room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		return
	for anchor in anchors.get_children():
		if String(anchor.get_meta("target_id", "")) != target_id:
			continue
		var at := (anchor as Node2D).global_position + Vector2(0, 14)
		var cast := CapturePose.cast_at(main.room.get_child(0), anchor as Node2D)
		if cast != null:
			var pose := CapturePose.beside(main.player, anchor as Node2D, cast)
			if not pose.is_empty():
				at = pose["position"]
				main.player.set("_facing", String(pose["face"]))
				main.player.set("_home_facing", String(pose["face"]))
		main.player.global_position = at
		_snap_camera()
		return
	push_error("TRAILER no anchor for %s" % target_id)


func _snap_camera() -> void:
	if main == null or main.player == null or main.player.get_parent() == null:
		return
	var camera: Node = main.player.get_parent().get_node_or_null("Camera2D")
	if camera != null and camera.has_method("snap_to_target"):
		camera.snap_to_target()


# --- cut list --------------------------------------------------------------

func _finish_shot() -> void:
	var shot: Dictionary = SHOTS[_shot_index]
	var end_frame := _frame - 1
	var record: Dictionary = {
		"name": String(shot["name"]),
		"start_frame": _start_frame,
		"end_frame": end_frame,
	}
	_written_shots.append(record)
	print("TRAILER_SHOT %s %d %d" % [record["name"], _start_frame, end_frame])
	_teardown()
	_shot_index += 1
	_active = false


func _finish_capture() -> void:
	var path := "%s/shots.json" % OUT_DIR
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("TRAILER could not write %s" % path)
	else:
		file.store_string(JSON.stringify({"shots": _written_shots, "total_frames": _frame}, "\t"))
		file.close()
	print("TRAILER_DONE %d" % _frame)
	_teardown()
	quit(0)
