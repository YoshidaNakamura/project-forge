extends RefCounted

## The frame while a line is up (studio review round 3, R3-08): it lifts only
## as far as the subjects need to stand above the box - the player, and the
## speaker or the fitting worked on - never the flat 26 world px that moved
## the whole frame for a wall fitting already above the box. The lift is a
## multiple of half a world pixel, like everything the camera does, and the
## floor the frame may run past (limit_bottom) extends by the lift alone.

const RoomCameraScript := preload("res://scripts/presentation/room_camera.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var room := Node2D.new()
	room.name = "Room"
	var player := Node2D.new()
	player.name = "Player"
	player.position = Vector2(240, 138)
	room.add_child(player)
	var camera := Camera2D.new()
	camera.set_script(RoomCameraScript)
	room.add_child(camera)
	tree.root.add_child(room)
	# The harness adds its nodes from _initialize, before the tree is ready,
	# so the camera's _ready is run by hand (as Main's boot is): it finds the
	# Player under its room, sets the room's limits and frames the player.
	camera._ready()
	a.equals(camera.target, player, "The camera finds the player under its room")
	a.equals(camera.zoom, Vector2(camera.follow_zoom, camera.follow_zoom), "The frame rests at the follow zoom")
	# The box as a 100% line has it: its top at 246 of the 360 canvas rows.
	var rows: float = 360.0 - (DialoguePanelScript.BOX_BOTTOM - DialoguePanelScript.BOX_HEIGHT)

	# Closed: no lift, the floor is the room's.
	a.equals(camera.lift(), 0.0, "No line, no lift")
	a.equals(camera.limit_bottom, int(camera.room_size.y), "...and the floor is the room's")

	# A line at the seal, the fitting above the player: both stand above the
	# box already, so the frame holds.
	var seal := Rect2(80, 80, 32, 32)
	camera.frame_line([seal], rows)
	camera.dialogue_open = true
	a.equals(camera.lift(), 0.0, "A line at the seal, with the player below it, lifts nothing")
	a.equals(camera._aim(), player.position, "...so the frame aims where it did")
	a.equals(camera.limit_bottom, int(camera.room_size.y), "...and the floor stays the room's")

	# Mara 30 world px south of the player: her feet would be under the box,
	# so the frame lifts - by half pixels, and only as far as she needs.
	var mara := Rect2(player.position + Vector2(-8, 30 - 12), Vector2(16, 24))
	camera.frame_line([mara], rows)
	var lift: float = camera.lift()
	a.is_true(lift > 0.0, "Mara south of the player lifts the frame (%.1f)" % lift)
	a.is_true(is_equal_approx(fmod(lift, 0.5), 0.0), "...by a multiple of half a world pixel (%.2f)" % lift)
	a.is_true(lift <= RoomCameraScript.LIFT_MAX, "...never past the most it ever lifted")
	var view_bottom: float = player.position.y + lift + 360.0 / camera.follow_zoom / 2.0
	var box_top: float = view_bottom - rows / camera.follow_zoom
	a.is_true(mara.end.y + RoomCameraScript.LIFT_CLEAR <= box_top + 0.5,
		"...just enough to keep her feet clear of the box (%.1f under %.1f)" % [mara.end.y, box_top])
	camera._frame()
	a.equals(camera.limit_bottom, int(ceilf(camera.room_size.y + lift)), "...and the floor extends by the lift alone")

	# A taller box (125%) asks for more.
	var taller: float = 360.0 - (DialoguePanelScript.BOX_BOTTOM - DialoguePanelScript.box_floor(1.25))
	camera.frame_line([mara], taller)
	a.is_true(camera.lift() > lift, "A taller box lifts further")

	# Closed again: nothing.
	camera.dialogue_open = false
	a.equals(camera.lift(), 0.0, "The line closes and the lift goes")
	a.equals(camera.limit_bottom, int(camera.room_size.y), "...with the floor")

	tree.root.remove_child(room)
	room.free()
