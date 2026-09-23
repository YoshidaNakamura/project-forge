extends SceneTree

## Frames for the store page's moving picture, played rather than staged.
##
## A still cannot show what the room does: the lamplight, a walk to the
## seal, the ring that answers a commit and the evidence card sliding in, the
## log line typing out. (The establishing shot moves the whole frame every
## frame; it cost more of itch's 3 MB screenshot limit than it earned.) This boots
## the real Main, drives real input on a fixed timeline, and saves every
## sixth frame (10 fps) for tools/build_trailer_gif.py to assemble.
##
## Run:  godot --path . --script res://tools/capture_trailer.gd
## Out:  build/trailer/frame_000.png ... at the window size (1280x720)
##
## Not headless (the headless renderer draws nothing). The window is parked in
## the screen's corner with no focus, like every capture tool here.

const OUT_DIR := "res://build/trailer"
const SAVE_ROOT := "user://saves_trailer_capture"
const CAPTURE_EVERY := 6  # 60 fps / 6 = 10 fps: a GIF of a moving camera cannot afford more
const WALK_FROM := Vector2(240, 138)

## The timeline, in physics frames at 60 per second. Capture starts once the
## room's half-second fade from black is over.
const T_CAPTURE := 36      # 0.6 s
const T_WALK_LEFT := 48    # 0.8 s
const T_WALK_UP := 135     # 2.25 s - at the seal's column
const T_STOP := 144        # 2.4 s - under the seal
const T_COMMIT := 180      # 3.0 s
const T_END := 396         # 6.6 s

var main
var _frame := 0
## Held in memory and written at the end: encoding a PNG mid-run stalled the
## main loop long enough that the next captures repeated a frame.
var _images: Array[Image] = []


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var out := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out)
	for file in DirAccess.get_files_at(out):
		if file.begins_with("frame_"):
			DirAccess.remove_absolute(out.path_join(file))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.configure_for_test(SAVE_ROOT)
	# The title card would fill the first seconds with black; the shot below
	# is the part worth watching.
	main.chapter_cards = false
	main.saves.clear_saves()
	var pinned: Array[String] = ["res://content/chapter_1.json"]
	main.chapter_paths = pinned
	main.chapter_path = "res://content/chapter_1.json"
	root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()


func _physics_process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		2:
			for _step in 8:
				if main.dialogue.visible:
					main.dialogue.dismiss()
					main._on_dialogue_dismissed()
			main.player.global_position = WALK_FROM
			var camera: Node = main.player.get_parent().get_node("Camera2D")
			camera.snap_to_target()
		T_WALK_LEFT:
			Input.action_press("move_left")
		T_WALK_UP:
			Input.action_release("move_left")
			Input.action_press("move_up")
		T_STOP:
			Input.action_release("move_up")
		T_COMMIT:
			if main.interaction.request_target("seal_c17", main.chapter.flags):
				main.dialogue.dismiss()
				main.dialogue.confirmed.emit()
	if _frame >= T_CAPTURE and _frame % CAPTURE_EVERY == 0:
		_images.append(root.get_texture().get_image())
	if _frame >= T_END:
		for index in _images.size():
			_images[index].save_png("%s/frame_%03d.png" % [OUT_DIR, index])
		print("TRAILER %d frames" % _images.size())
		main.saves.clear_saves()
		return true
	return false
