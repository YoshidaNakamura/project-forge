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
## Store mode (studio review round 2, R2-01): "-- <label> store" shoots
## STORE_SHOTS - the title's key art, the store plates, each room whole -
## with everything that is the interface's rather than the room's hidden
## (the HUD layer, and with it the prompt and the captions; the target
## bracket; the interest glints), the room's life and lights held steady on
## their first frame, and the chapter's first duty current, its hero pool
## lit. Each store shot boots its chapter afresh, so nothing one pose sets
## reaches the next. A pose with no duty in frame gets a capture-only hero
## pool on `hero` (world px); "vignette": false turns the lens vignette off.
## A `key` shot is 1288x724 - the size title_screen.gd's whole-pixel drift
## needs - stitched from four frames with the camera moved by whole world
## pixels (KEY_STEPS; the room is lit on its own texel grid, so it renders
## the same wherever the camera stands - the overlaps are checked), no
## resampling. The plates are framed by measurement (tools/art_metrics.py
## plates): the subject the brightest cell, the corners dark.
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
const STORE_SHOTS := [
	{"name": "12_room_cargo_whole", "chapter": 1, "whole": true},
	{"name": "13_room_growth_whole", "chapter": 2, "whole": true},
	{"name": "14_room_holding_whole", "chapter": 3, "whole": true},
	# Chapter 1's case, in one frame (studio review round 3, R3-04 after
	# R3-03): the auditor on the deck under the empty cradle 2-4 (belt cell
	# (17, 11), x 272..287, y 176..191), facing west along the melt line
	# (deck row 193, x 80..279), the capture-only warm pool over the cradle
	# as the key light - set a few px east and south of the slot's centre,
	# so its light reaches the print trail (x 291..321, rows 195..207),
	# painted at the deck's lit step and unreadable in shadow; the clean B6
	# faces on lane 1 above the slot, the gallery's three figures along the
	# top.
	# The frame runs from the window band (y 36) to under the prints (y
	# 217), its subject right of centre, so the title's wordmark and menu
	# stand over the wall under the scrim, clear of the pipe runs (x 192:
	# they start 504 px in). The player stands at (280, 211): their head
	# clear of the line's scorch row (194), their boots at 219 - the frame
	# cuts the last row, since the figures' heads (y 39) hold the top.
	{"name": "key_cargo", "chapter": 1, "player": Vector2(280, 211), "face": "W",
		"focus": Vector2(226, 127), "hero": Vector2(290, 188), "key": true, "vignette": false},
	# The store cover's scene: Mara and the auditor face to face under a
	# capture-only warm pool, the CAM 04 still on its monitor beside them
	# (tools/build_cover_image.py crops it; round 2 sign-off).
	{"name": "cover_mara", "chapter": 1, "at": "mara", "beside": true, "focus": Vector2(430, 212),
		"hero": Vector2(410, 200), "vignette": false},
	{"name": "08_plate_bay", "chapter": 1, "player": Vector2(140, 112), "face": "S", "focus": Vector2(200, 90)},
	{"name": "09_plate_ring", "chapter": 2, "player": Vector2(88, 176), "face": "W", "focus": Vector2(160, 180)},
	{"name": "plate_holding", "chapter": 3, "at": "cell_seven", "offset": Vector2(-14, 0), "face": "E", "focus": Vector2(400, 150)},
]
const KEY_SIZE := Vector2i(1288, 724)
## The camera's steps for the key art's four frames, world px: 4 screen px
## each at the follow zoom on the 2x window, so 8 across and 4 down.
const KEY_STEPS := [Vector2(0, 0), Vector2(2, 0), Vector2(0, 1), Vector2(2, 1)]
const HERO_COLOUR := Color(1.0, 0.86, 0.67)
const HERO_SCALE := 1.1

var main
var _index := 0
var _settle := 0
var _staged := false
var _chapter := 0
var _out_dir := "res://build/golden/after"
var _light := {}
var _store := false
var _shots: Array = SHOTS
var _key_images: Array[Image] = []


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out_dir = "res://build/golden/%s" % args[0]
	for arg in args.slice(1):
		if String(arg) == "store":
			_store = true
			_shots = STORE_SHOTS
			continue
		var pair := String(arg).split("=")
		if pair.size() == 2:
			_light[pair[0]] = pair[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


func _process(_delta: float) -> bool:
	if _index >= _shots.size():
		_teardown()
		return true
	var shot: Dictionary = _shots[_index]
	if not _staged:
		_stage(shot)
		_staged = true
		_settle = 0
		_key_images.clear()
		return false
	_settle += 1
	if _store:
		_hide_interface()
	if _settle == SETTLE_FRAMES - 4:
		_frame(shot)
	if _settle < SETTLE_FRAMES:
		return false
	if bool(shot.get("key", false)):
		# The key art: this frame, then the camera a step on, until the four
		# frames are in.
		if _key_images.is_empty() and main.player != null 				and (main.player as Node2D).global_position.distance_to(_posed) > 0.5:
			print("GOLDEN %s: the player drifted from %s to %s" % [shot["name"], _posed, (main.player as Node2D).global_position])
		_key_images.append(root.get_texture().get_image())
		if _key_images.size() < KEY_STEPS.size():
			_settle = SETTLE_FRAMES - 8
			return false
		_save_key(String(shot["name"]))
		_index += 1
		_staged = false
		return false
	# A pose the physics moved is not the pose that was staged.
	if (shot.has("at") or shot.has("player")) and main.player != null \
			and (main.player as Node2D).global_position.distance_to(_posed) > 0.5:
		print("GOLDEN %s: the player drifted from %s to %s" % [shot["name"], _posed, (main.player as Node2D).global_position])
	_capture(String(shot["name"]))
	_index += 1
	_staged = false
	return false


func _stage(shot: Dictionary) -> void:
	var chapter := int(shot["chapter"])
	if _store or chapter != _chapter or main == null:
		_teardown()
		_boot(CHAPTERS[chapter])
		_chapter = chapter
		main._dismiss_title()
	_drain_dialogue()
	_set_light()
	if main.hud != null:
		main.hud.visible = false
	if _store:
		_hold_still(shot)
	if shot.has("player") and main.player != null:
		var face := String(shot.get("face", "S"))
		main.player.global_position = shot["player"]
		main.player.set("_facing", face)
		main.player.set("_home_facing", face)
		_posed = shot["player"]
		_check_pose(String(shot["name"]))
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
	if not bool(shot.get("vignette", true)):
		var lights := _lights()
		var map = lights.get("_map_material") if lights != null else null
		if map != null:
			map.set_shader_parameter("vignette_corner", 1.0)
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
	if bool(shot.get("key", false)):
		focus += KEY_STEPS[mini(_key_images.size(), KEY_STEPS.size() - 1)]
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


## Store mode: the room's life and lights on their first frame, the first
## duty current, and - where no duty's pool is in frame - a pool of the
## capture's own on `hero`.
func _hold_still(shot: Dictionary) -> void:
	if main.room == null or main.room.get_child_count() == 0:
		return
	var instance: Node = main.room.get_child(0)
	var life: Node = instance.get_node_or_null("RoomLife")
	if life != null:
		life.set("steady", true)
	var lights := _lights()
	if lights != null:
		lights.set("steady", true)
	main._light_objectives()
	if shot.has("hero") and lights != null and lights.has_method("_mirror"):
		var light := PointLight2D.new()
		light.name = "StoreHero"
		light.position = (lights as Node2D).to_local((instance as Node2D).to_global(shot["hero"]))
		light.color = HERO_COLOUR
		light.texture = load("res://assets/art/light_cookie.png")
		light.texture_scale = HERO_SCALE
		var current: Dictionary = lights.get("HERO_CURRENT")
		light.energy = float(current.get(String(instance.name), 1.3)) * float(lights.get("energy_scale")) / 2.0
		lights.add_child(light)
		lights.call("_mirror", light, 1.0)


## Store mode, every frame: nothing of the interface over the room.
func _hide_interface() -> void:
	if main == null:
		return
	if main.hud != null:
		main.hud.visible = false
	var marker = main.get("_target_marker")
	if marker != null and is_instance_valid(marker):
		marker.visible = false
	var glints = main.get("_glints")
	if glints is Dictionary:
		for glint in (glints as Dictionary).values():
			if is_instance_valid(glint):
				(glint as CanvasItem).visible = false


func _lights() -> Node:
	if main == null or main.room == null or main.room.get_child_count() == 0:
		return null
	return main.room.get_child(0).get_node_or_null("AutoLights")


## The key art from its four frames: the first whole, the others' new
## columns and rows beside and under it. Where they overlap they must agree.
func _save_key(name: String) -> void:
	var a: Image = _key_images[0]
	var w := a.get_width()
	var h := a.get_height()
	var dx := KEY_SIZE.x - w
	var dy := KEY_SIZE.y - h
	var out := Image.create(KEY_SIZE.x, KEY_SIZE.y, false, a.get_format())
	out.blit_rect(a, Rect2i(0, 0, w, h), Vector2i.ZERO)
	out.blit_rect(_key_images[1], Rect2i(w - dx, 0, dx, h), Vector2i(w, 0))
	out.blit_rect(_key_images[2], Rect2i(0, h - dy, w, dy), Vector2i(0, h))
	out.blit_rect(_key_images[3], Rect2i(w - dx, h - dy, dx, dy), Vector2i(w, h))
	if OS.get_environment("GOLDEN_KEY_FRAMES") == "1":
		for step in KEY_STEPS.size():
			_key_images[step].save_png("%s/%s_f%d.png" % [_out_dir, name, step])
	for step in range(1, KEY_STEPS.size()):
		var shift := Vector2i(KEY_STEPS[step] * 4.0)
		print("GOLDEN %s: frame %d agrees with the first on %.2f%% of their overlap" % [
			name, step, 100.0 * _agreement(a, _key_images[step], shift)])
	var path := "%s/%s.png" % [_out_dir, name]
	if out.save_png(path) != OK:
		push_error("GOLDEN could not save %s" % path)
		return
	print("GOLDEN %s (%dx%d)" % [path, out.get_width(), out.get_height()])


## The share of sampled pixels where `b` shows what `a` shows `shift` on.
static func _agreement(a: Image, b: Image, shift: Vector2i) -> float:
	var same := 0
	var total := 0
	for y in range(0, a.get_height() - shift.y, 6):
		for x in range(0, a.get_width() - shift.x, 6):
			total += 1
			var pa := a.get_pixel(x + shift.x, y + shift.y)
			var pb := b.get_pixel(x, y)
			if absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b) < 0.02:
				same += 1
	return float(same) / maxf(1.0, float(total))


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
