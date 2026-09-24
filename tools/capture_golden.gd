extends SceneTree

## Golden captures: the same poses, every time, for before/after sheets.
##
## An art change is judged against the frame it replaced, and a frame staged
## by hand once is not the same frame twice. This boots the real game and
## shoots a fixed set of poses with the HUD and the target bracket off: each
## room whole at the establishing zoom, and close-ups at the follow zoom on
## the cast, DV-4 and the first sign. Run it before a change (label
## "before") and after, then compare build/golden/before with the new set.
##
## Run:  godot --path . --audio-driver Dummy --script res://tools/capture_golden.gd -- <label> [light options]
## Out:  build/golden/<label>/*.png at the window size (1280x720)
##
## Light options set the room's light map for an A/B (light_map.gdshader):
## band=off, bands=<steps per unit>, dither=<fringe width>; and the glows'
## (pixel_glow.gdshader): glow_steps=<n>, glow_dither=<fringe width>.
##
## Not headless (the headless renderer draws nothing); parked in the screen's
## corner without focus, like the other capture tools.

const CapturePose := preload("res://tools/capture_pose.gd")
const SAVE_ROOT := "user://saves_golden_capture"
const SETTLE_FRAMES := 40
var _posed := Vector2.ZERO
const CHAPTERS := {
	1: "res://content/chapter_1.json",
	2: "res://content/chapter_2.json",
	3: "res://content/chapter_3.json",
}

## whole: the room at the establishing zoom. Otherwise the player stands at
## the anchor `at` plus `offset`, facing `face` - or, `beside` one of the
## cast, level with them and facing them (capture_pose.gd) - and the camera
## holds `focus` (world px) at the follow zoom.
const SHOTS := [
	{"name": "12_room_cargo_whole", "chapter": 1, "whole": true},
	{"name": "13_room_growth_whole", "chapter": 2, "whole": true},
	{"name": "14_room_holding_whole", "chapter": 3, "whole": true},
	{"name": "15_close_mara", "chapter": 1, "at": "mara", "beside": true, "focus": Vector2(430, 212)},
	{"name": "16_close_rask", "chapter": 2, "at": "rask", "beside": true, "focus": Vector2(0, 0)},
	{"name": "17_close_holm", "chapter": 3, "at": "holm", "beside": true, "focus": Vector2(0, 0)},
	{"name": "18_close_dv4", "chapter": 3, "at": "cell_seven", "offset": Vector2(-14, 0), "face": "E", "focus": Vector2(0, 0)},
	{"name": "19_close_seal", "chapter": 1, "at": "seal_c17", "offset": Vector2(0, 14), "face": "N", "focus": Vector2(0, 0)},
]

var main
var _index := 0
var _settle := 0
var _staged := false
var _chapter := 0
var _out_dir := "res://build/golden/after"
var _light := {}


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out_dir = "res://build/golden/%s" % args[0]
	for arg in args.slice(1):
		var pair := String(arg).split("=")
		if pair.size() == 2:
			_light[pair[0]] = pair[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


func _process(_delta: float) -> bool:
	if _index >= SHOTS.size():
		_teardown()
		return true
	var shot: Dictionary = SHOTS[_index]
	if not _staged:
		_stage(shot)
		_staged = true
		_settle = 0
		return false
	_settle += 1
	if _settle == SETTLE_FRAMES - 4:
		_frame(shot)
	if _settle < SETTLE_FRAMES:
		return false
	# A pose the physics moved is not the pose that was staged.
	if shot.has("at") and main.player != null and (main.player as Node2D).global_position.distance_to(_posed) > 0.5:
		print("GOLDEN %s: the player drifted from %s to %s" % [shot["name"], _posed, (main.player as Node2D).global_position])
	_capture(String(shot["name"]))
	_index += 1
	_staged = false
	return false


func _stage(shot: Dictionary) -> void:
	var chapter := int(shot["chapter"])
	if chapter != _chapter or main == null:
		_teardown()
		_boot(CHAPTERS[chapter])
		_chapter = chapter
		main._dismiss_title()
	_drain_dialogue()
	_set_light()
	if main.hud != null:
		main.hud.visible = false
	if shot.has("at"):
		var anchor := _anchor(String(shot["at"]))
		if anchor != null and main.player != null:
			var at: Vector2 = anchor.global_position + Vector2(shot.get("offset", Vector2.ZERO))
			var face := String(shot.get("face", "S"))
			if bool(shot.get("beside", false)):
				var pose := CapturePose.beside(main.player, anchor, CapturePose.cast_at(main.room.get_child(0), anchor))
				if pose.is_empty():
					print("GOLDEN %s: no clear side beside %s" % [shot["name"], shot["at"]])
				else:
					at = pose["position"]
					face = pose["face"]
			main.player.global_position = at
			main.player.set("_facing", face)
			main.player.set("_home_facing", face)
			_posed = at
			_check_pose(String(shot["name"]))


## The camera, after the room has settled: whole rooms at the establishing
## zoom; close shots at the follow zoom on the anchor, or on `focus` when set.
func _frame(shot: Dictionary) -> void:
	var camera := _camera()
	if camera == null:
		return
	if bool(shot.get("whole", false)):
		camera.set("_establish", 0.0)
		camera.call("_frame")
		camera.reset_smoothing()
		return
	camera.set("target", null)
	camera.zoom = Vector2(camera.get("follow_zoom"), camera.get("follow_zoom"))
	var focus: Vector2 = shot.get("focus", Vector2.ZERO)
	if focus == Vector2.ZERO:
		var anchor := _anchor(String(shot["at"]))
		focus = anchor.global_position if anchor != null else main.player.global_position
	camera.global_position = focus
	camera.reset_smoothing()
	var marker = main.get("_target_marker")
	if marker != null and is_instance_valid(marker):
		marker.visible = false


func _set_light() -> void:
	if _light.is_empty() or main.room == null or main.room.get_child_count() == 0:
		return
	var lights: Node = main.room.get_child(0).get_node_or_null("AutoLights")
	var material = lights.get("_map_material") if lights != null else null
	if material == null:
		return
	if _light.has("band"):
		material.set_shader_parameter("band_enabled", _light["band"] != "off")
	if _light.has("bands"):
		material.set_shader_parameter("bands", float(_light["bands"]))
	if _light.has("dither"):
		material.set_shader_parameter("dither_width", float(_light["dither"]))
	var glow = lights.get("_glow_material")
	if glow != null and _light.has("glow_dither"):
		glow.set_shader_parameter("dither_width", float(_light["glow_dither"]))
	if glow != null and _light.has("glow_steps"):
		glow.set_shader_parameter("steps", float(_light["glow_steps"]))


func _camera() -> Camera2D:
	if main == null or main.player == null or main.player.get_parent() == null:
		return null
	return main.player.get_parent().get_node_or_null("Camera2D") as Camera2D


func _anchor(target_id: String) -> Node2D:
	if main == null or main.room == null or main.room.get_child_count() == 0:
		return null
	var anchors: Node = main.room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		return null
	for anchor in anchors.get_children():
		if anchor.has_meta("target_id") and String(anchor.get_meta("target_id")) == target_id:
			return anchor as Node2D
	print("GOLDEN no anchor %s" % target_id)
	return null


## A pose the player could not reach is a lie on a store page: warn when the
## player's feet sit inside a wall.
func _check_pose(name: String) -> void:
	var space := (main.player as Node2D).get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = (main.player as Node2D).global_position
	query.collide_with_areas = false
	for hit in space.intersect_point(query, 8):
		if hit.get("collider") != main.player:
			print("GOLDEN %s: the player stands inside %s" % [name, hit.get("collider")])


func _boot(chapter_path: String) -> void:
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
	if main == null:
		return
	if main.saves != null:
		main.saves.clear_saves()
	if main.get_parent() == root:
		root.remove_child(main)
	main.free()
	main = null


func _drain_dialogue() -> void:
	for _step in 8:
		if main.dialogue == null or not main.dialogue.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _capture(name: String) -> void:
	var image := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out_dir, name]
	if image == null or image.save_png(path) != OK:
		push_error("GOLDEN could not save %s" % path)
		return
	print("GOLDEN %s" % path)
