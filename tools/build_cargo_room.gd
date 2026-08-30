extends SceneTree
## Headless builder: TileSet + painted cargo_room + player sprite.
## Run: godot --headless --path . --script res://tools/build_cargo_room.gd

const TILE := 16
const ART_TILES := "res://assets/art/cargo_tiles.png"
const ART_WORKER := "res://assets/art/worker.png"
const ART_MARA := "res://assets/art/mara.png"
const ART_CROWD := "res://assets/art/crowd_strip.png"
const ART_SURV := "res://assets/art/surveillance.png"
const ART_SIGNS := "res://assets/art/signs.png"
const ART_LIGHT := "res://assets/art/light_cookie.png"
const TILESET_PATH := "res://assets/art/cargo_tileset.tres"
const ROOM_PATH := "res://scenes/cargo_room.tscn"
const PLAYER_PATH := "res://scenes/player.tscn"

# Atlas tile ids (row-major in cargo_tiles.png)
enum T {
	FLOOR = 0,
	SEAM_H = 1,
	SEAM_V = 2,
	HAZ_H = 3,
	HAZ_V = 4,
	WALL_N = 5,
	WALL_S = 6,
	WALL_W = 7,
	WALL_E = 8,
	INNER = 9,
	OUTER = 10,
	RAIL_H = 11,
	RAIL_V = 12,
	BULK_C = 13,
	BULK_O = 14,
	TERM_BASE = 15,
	TERM_SCR = 16,
	CRATE = 17,
	BIO6 = 18,
	PIPE_H = 19,
	PIPE_V = 20,
	PIPE_EL = 21,
	VENT_A = 22,
	VENT_B = 23,
	PLANTER = 24,
	VINE_S = 25,
	VINE_D = 26,
	WINDOW = 27,
	STAR = 28,
	STATUS = 29,
}


func _init() -> void:
	var err := _build()
	if err != OK:
		push_error("build_cargo_room failed: %s" % error_string(err))
		quit(1)
	else:
		print("build_cargo_room: OK")
		quit(0)


func _atlas(id: int) -> Vector2i:
	return Vector2i(id % 16, id / 16)


func _build() -> Error:
	var player_err := _ensure_player_sprite()
	if player_err != OK:
		return player_err

	var tileset := _make_tileset()
	var save_ts := ResourceSaver.save(tileset, TILESET_PATH)
	if save_ts != OK:
		return save_ts

	var room := _make_room(tileset)
	var packed := PackedScene.new()
	var pack_err := packed.pack(room)
	if pack_err != OK:
		return pack_err
	var save_room := ResourceSaver.save(packed, ROOM_PATH)
	if save_room != OK:
		return save_room

	# Restore Player as a packed-scene instance (pack embeds a full copy otherwise).
	return _reinject_player_instance()


# Tiles the player cannot walk through. Deliberately excludes RAIL_H/RAIL_V:
# the rail lane spans the full width at y=10-11 and the interaction anchors sit
# on both sides of it, so a solid rail would cut the room in two and make the
# chapter unwinnable. Pipes, vents, vines, hazard stripes and seams are floor
# markings or wall dressing and stay walkable.
const SOLID_TILES := [
	T.WALL_N, T.WALL_S, T.WALL_W, T.WALL_E, T.INNER, T.OUTER,
	T.WINDOW, T.STAR,
	T.BULK_C, T.TERM_BASE, T.TERM_SCR, T.CRATE, T.BIO6, T.PLANTER,
]


func _make_tileset() -> TileSet:
	var tex: Texture2D = load(ART_TILES)
	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(TILE, TILE)
	for id in range(33):
		var coords := _atlas(id)
		if not source.has_tile(coords):
			source.create_tile(coords)
	var tileset := TileSet.new()
	tileset.add_source(source, 0)

	# Physics layer 0 -> collision layer 1, which is what the player body masks.
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)
	tileset.set_physics_layer_collision_mask(0, 1)
	var half := float(TILE) / 2.0
	var square := PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])
	for id in SOLID_TILES:
		var solid_coords := _atlas(id)
		var data := source.get_tile_data(solid_coords, 0)
		if data == null:
			continue
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)
	return tileset


func _set_cell(layer: TileMapLayer, x: int, y: int, tile_id: int) -> void:
	layer.set_cell(Vector2i(x, y), 0, _atlas(tile_id))


func _blocks_decor(x: int, y: int) -> bool:
	# Pipes / planters / vines / extra crates must not cover stands, Mara's
	# empty margin, the BIO-6 rail, spawn pad, or window bands.
	if y <= 3 or x >= 36:
		return true
	if y >= 10 and y <= 11:
		return true
	if x >= 5 and x <= 7 and y >= 6 and y <= 8:
		return true
	if x >= 30 and x <= 32 and y >= 5 and y <= 7:
		return true
	if x >= 23 and x <= 27 and y >= 12 and y <= 15:
		return true
	if x >= 31 and x <= 33 and y >= 15 and y <= 18:
		return true
	if x >= 3 and x <= 5 and y >= 17 and y <= 19:
		return true
	return false


func _set_decor(layer: TileMapLayer, x: int, y: int, tile_id: int) -> void:
	if _blocks_decor(x, y):
		return
	_set_cell(layer, x, y, tile_id)


func _fill_rect(layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int, tile_id: int) -> void:
	for y in range(y0, y1):
		for x in range(x0, x1):
			_set_cell(layer, x, y, tile_id)


func _paint_floor_walls(layer: TileMapLayer) -> void:
	# Visible footprint ~40x23 tiles covering 640x360
	_fill_rect(layer, 0, 0, 40, 23, T.FLOOR)
	# Seams for readable plating
	for x in range(1, 39, 4):
		for y in range(4, 20):
			_set_cell(layer, x, y, T.SEAM_V)
	for y in range(5, 20, 3):
		for x in range(1, 39):
			_set_cell(layer, x, y, T.SEAM_H)
	# Outer walls
	for x in range(0, 40):
		_set_cell(layer, x, 0, T.WALL_N)
		_set_cell(layer, x, 1, T.WALL_N)
		_set_cell(layer, x, 21, T.WALL_S)
		_set_cell(layer, x, 22, T.WALL_S)
	for y in range(0, 23):
		_set_cell(layer, 0, y, T.WALL_W)
		_set_cell(layer, 1, y, T.WALL_W)
		_set_cell(layer, 38, y, T.WALL_E)
		_set_cell(layer, 39, y, T.WALL_E)
	_set_cell(layer, 0, 0, T.INNER)
	_set_cell(layer, 39, 0, T.OUTER)
	_set_cell(layer, 0, 22, T.OUTER)
	_set_cell(layer, 39, 22, T.INNER)
	# Hazard near seal / lane edges
	for x in range(3, 10):
		_set_cell(layer, x, 6, T.HAZ_H)
	for y in range(7, 12):
		_set_cell(layer, 10, y, T.HAZ_V)
	# North observation glass + starfield
	for x in range(4, 36):
		_set_cell(layer, x, 2, T.WINDOW)
		_set_cell(layer, x, 3, T.STAR)
	# East starfield window band (just inside east wall)
	for y in range(2, 21):
		_set_cell(layer, 36, y, T.WINDOW)
		_set_cell(layer, 37, y, T.STAR)


func _paint_machinery(layer: TileMapLayer) -> void:
	# Cargo rail / BIO-6 center lane — keep letters readable, no crates on rail
	for x in range(4, 36):
		_set_cell(layer, x, 10, T.RAIL_H)
		_set_cell(layer, x, 11, T.RAIL_H)
	for x in range(16, 21):
		_set_cell(layer, x, 10, T.BIO6)
	_set_cell(layer, 18, 11, T.BIO6)
	_set_cell(layer, 4, 9, T.RAIL_V)
	_set_cell(layer, 4, 12, T.RAIL_V)
	_set_cell(layer, 35, 9, T.RAIL_V)
	_set_cell(layer, 35, 12, T.RAIL_V)
	# Seal bulkhead upper-left (silhouette for Seal C-17)
	_set_cell(layer, 4, 5, T.BULK_O)
	_set_cell(layer, 5, 5, T.BULK_C)
	_set_cell(layer, 6, 5, T.BULK_C)
	_set_cell(layer, 5, 6, T.BULK_O)
	_set_cell(layer, 6, 6, T.STATUS)
	# Terminal upper-right
	_set_cell(layer, 30, 4, T.TERM_BASE)
	_set_cell(layer, 31, 4, T.TERM_SCR)
	_set_cell(layer, 32, 4, T.TERM_BASE)
	_set_cell(layer, 30, 5, T.TERM_BASE)
	_set_cell(layer, 31, 5, T.CRATE)
	# Surveillance console footprint lower-right
	_set_cell(layer, 31, 15, T.TERM_BASE)
	_set_cell(layer, 32, 15, T.TERM_SCR)
	_set_cell(layer, 31, 16, T.CRATE)
	_set_cell(layer, 32, 16, T.TERM_BASE)
	# Pipe cluster: mid-north, east of seal stand
	for x in range(11, 18):
		_set_decor(layer, x, 7, T.PIPE_H)
	_set_decor(layer, 18, 7, T.PIPE_EL)
	_set_decor(layer, 18, 8, T.PIPE_V)
	_set_decor(layer, 18, 9, T.PIPE_V)
	# West riser + south spur (skips spawn pad)
	for y in range(8, 10):
		_set_decor(layer, 3, y, T.PIPE_V)
	for y in range(12, 17):
		_set_decor(layer, 3, y, T.PIPE_V)
	_set_decor(layer, 3, 16, T.PIPE_EL)
	for x in range(4, 9):
		_set_decor(layer, x, 16, T.PIPE_H)
	# South of rail, west of Mara's empty margin
	for x in range(8, 16):
		_set_decor(layer, x, 13, T.PIPE_H)
	_set_decor(layer, 16, 13, T.PIPE_EL)
	_set_decor(layer, 16, 14, T.PIPE_V)
	# North of rail, mid-east
	for x in range(21, 29):
		_set_decor(layer, x, 8, T.PIPE_H)
	_set_decor(layer, 29, 8, T.PIPE_EL)
	_set_decor(layer, 29, 9, T.PIPE_V)
	# Lower-east run west of surveillance
	for y in range(17, 19):
		_set_decor(layer, 22, y, T.PIPE_V)
	_set_decor(layer, 22, 19, T.PIPE_EL)
	for x in range(23, 30):
		_set_decor(layer, x, 19, T.PIPE_H)
	# Under-glass pipe run (y=4 is below the north star band)
	for x in range(12, 24):
		_set_decor(layer, x, 4, T.PIPE_H)
	# Vent clusters
	_set_decor(layer, 24, 8, T.VENT_A)
	_set_decor(layer, 25, 8, T.VENT_B)
	_set_decor(layer, 11, 14, T.VENT_A)
	_set_decor(layer, 12, 14, T.VENT_B)
	_set_decor(layer, 27, 17, T.VENT_A)
	_set_decor(layer, 28, 17, T.VENT_B)
	_set_decor(layer, 16, 16, T.VENT_A)
	_set_decor(layer, 33, 8, T.VENT_B)
	_set_decor(layer, 21, 6, T.VENT_A)
	_set_decor(layer, 22, 6, T.VENT_B)
	# West greenhouse cluster
	_set_decor(layer, 8, 15, T.PLANTER)
	_set_decor(layer, 8, 14, T.VINE_S)
	_set_decor(layer, 9, 15, T.PLANTER)
	_set_decor(layer, 9, 14, T.VINE_D)
	_set_decor(layer, 10, 16, T.PLANTER)
	_set_decor(layer, 10, 15, T.VINE_S)
	# Mid-south planter bed
	_set_decor(layer, 16, 18, T.PLANTER)
	_set_decor(layer, 16, 17, T.VINE_S)
	_set_decor(layer, 17, 18, T.PLANTER)
	_set_decor(layer, 17, 17, T.VINE_D)
	_set_decor(layer, 18, 19, T.PLANTER)
	_set_decor(layer, 18, 18, T.VINE_S)
	# East-north planters (left of terminal stand)
	_set_decor(layer, 26, 6, T.PLANTER)
	_set_decor(layer, 26, 5, T.VINE_D)
	_set_decor(layer, 27, 6, T.PLANTER)
	_set_decor(layer, 27, 5, T.VINE_S)
	# East of Mara's empty margin
	_set_decor(layer, 29, 14, T.PLANTER)
	_set_decor(layer, 29, 13, T.VINE_S)
	_set_decor(layer, 30, 14, T.PLANTER)
	# Pipe-seam greenery
	_set_decor(layer, 12, 8, T.VINE_S)
	_set_decor(layer, 11, 7, T.VINE_D)
	_set_decor(layer, 23, 9, T.VINE_S)
	# South-west near cargo sign (off spawn pad)
	_set_decor(layer, 7, 19, T.PLANTER)
	_set_decor(layer, 7, 18, T.VINE_S)
	# Crates / bulk along walls — not crowding Mara
	_set_decor(layer, 7, 13, T.CRATE)
	_set_decor(layer, 4, 14, T.CRATE)
	_set_decor(layer, 14, 16, T.CRATE)
	_set_decor(layer, 20, 16, T.CRATE)
	_set_decor(layer, 22, 18, T.CRATE)
	_set_decor(layer, 33, 12, T.CRATE)
	_set_decor(layer, 34, 18, T.CRATE)
	_set_decor(layer, 3, 8, T.CRATE)
	_set_decor(layer, 28, 9, T.CRATE)
	_set_decor(layer, 12, 9, T.CRATE)
	_set_decor(layer, 12, 12, T.CRATE)
	_set_decor(layer, 20, 9, T.CRATE)
	_set_decor(layer, 20, 12, T.CRATE)
	_set_decor(layer, 2, 12, T.BULK_C)
	_set_decor(layer, 2, 13, T.BULK_O)
	_set_decor(layer, 34, 13, T.BULK_O)
	_set_decor(layer, 34, 14, T.CRATE)


func _paint_signage(layer: TileMapLayer) -> void:
	# Floor hazard ticks; readable signs are Sprite2D overlays
	_set_cell(layer, 4, 17, T.HAZ_H)
	_set_cell(layer, 5, 17, T.HAZ_H)
	_set_cell(layer, 6, 17, T.HAZ_H)
	_set_cell(layer, 20, 13, T.HAZ_V)
	_set_cell(layer, 20, 14, T.HAZ_V)
	_set_cell(layer, 20, 19, T.HAZ_H)
	_set_cell(layer, 21, 19, T.HAZ_H)
	_set_cell(layer, 28, 19, T.HAZ_H)
	_set_cell(layer, 29, 19, T.HAZ_H)
	_set_cell(layer, 28, 6, T.HAZ_H)
	_set_cell(layer, 29, 6, T.HAZ_H)


func _make_atlas_tex(path: String, region: Rect2) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = load(path)
	at.region = region
	at.filter_clip = true
	return at


func _make_room(tileset: TileSet) -> Node2D:
	var root := Node2D.new()
	root.name = "CargoRoom"

	var floor_layer := TileMapLayer.new()
	floor_layer.name = "FloorAndWalls"
	floor_layer.tile_set = tileset
	floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint_floor_walls(floor_layer)
	root.add_child(floor_layer)
	floor_layer.owner = root

	var mach_layer := TileMapLayer.new()
	mach_layer.name = "MachineryAndGreenery"
	mach_layer.tile_set = tileset
	mach_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint_machinery(mach_layer)
	root.add_child(mach_layer)
	mach_layer.owner = root

	var sign_layer := TileMapLayer.new()
	sign_layer.name = "Signage"
	sign_layer.tile_set = tileset
	sign_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint_signage(sign_layer)
	root.add_child(sign_layer)
	sign_layer.owner = root

	# Crowd behind north glass (non-interactive)
	var crowd := AnimatedSprite2D.new()
	crowd.name = "CrowdBehindGlass"
	crowd.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crowd.position = Vector2(320, 44)
	crowd.z_index = 1
	var crowd_frames := SpriteFrames.new()
	crowd_frames.add_animation("walk")
	crowd_frames.set_animation_speed("walk", 4.0)
	crowd_frames.set_animation_loop("walk", true)
	# Frame A: phase-0 silhouettes; Frame B: phase-1 silhouettes (from strip layout)
	var crowd_tex: Texture2D = load(ART_CROWD)
	var crowd_img := crowd_tex.get_image()
	var frame0 := Image.create(72, 20, false, Image.FORMAT_RGBA8)
	var frame1 := Image.create(72, 20, false, Image.FORMAT_RGBA8)
	frame0.fill(Color(0, 0, 0, 0))
	frame1.fill(Color(0, 0, 0, 0))
	for fig in range(3):
		frame0.blit_rect(crowd_img, Rect2i(fig * 24, 0, 12, 20), Vector2i(fig * 24 + 6, 0))
		frame1.blit_rect(crowd_img, Rect2i(fig * 24 + 12, 0, 12, 20), Vector2i(fig * 24 + 6, 0))
	crowd_frames.add_frame("walk", ImageTexture.create_from_image(frame0))
	crowd_frames.add_frame("walk", ImageTexture.create_from_image(frame1))
	crowd.sprite_frames = crowd_frames
	crowd.autoplay = "walk"
	root.add_child(crowd)
	crowd.owner = root

	# Interaction anchors (keep target_id + collision_layer=2)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24, 24)
	var anchors := Node2D.new()
	anchors.name = "InteractionAnchors"
	root.add_child(anchors)
	anchors.owner = root

	var seal := _make_anchor("SealC17", Vector2(96, 112), "seal_c17", shape)
	anchors.add_child(seal)
	seal.owner = root
	seal.get_child(0).owner = root

	var terminal := _make_anchor("CargoTerminal", Vector2(496, 96), "cargo_terminal", shape)
	anchors.add_child(terminal)
	terminal.owner = root
	terminal.get_child(0).owner = root

	var mara_anchor := _make_anchor("Mara", Vector2(400, 216), "mara", shape)
	anchors.add_child(mara_anchor)
	mara_anchor.owner = root
	mara_anchor.get_child(0).owner = root

	var surv_anchor := _make_anchor("SurveillanceStation", Vector2(512, 264), "surveillance_station", shape)
	anchors.add_child(surv_anchor)
	surv_anchor.owner = root
	surv_anchor.get_child(0).owner = root

	# Mara sprite
	var mara_sprite := AnimatedSprite2D.new()
	mara_sprite.name = "MaraSprite"
	mara_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mara_sprite.position = Vector2(400, 204)
	mara_sprite.z_index = 2
	var mara_frames := SpriteFrames.new()
	mara_frames.add_animation("idle_s")
	mara_frames.set_animation_speed("idle_s", 2.0)
	mara_frames.set_animation_loop("idle_s", true)
	mara_frames.add_frame("idle_s", _make_atlas_tex(ART_MARA, Rect2(64, 0, 16, 24)))
	mara_frames.add_frame("idle_s", _make_atlas_tex(ART_MARA, Rect2(0, 24, 16, 24)))
	mara_sprite.sprite_frames = mara_frames
	mara_sprite.autoplay = "idle_s"
	root.add_child(mara_sprite)
	mara_sprite.owner = root

	# Surveillance still (scaled to station)
	var surv_sprite := Sprite2D.new()
	surv_sprite.name = "SurveillanceScreen"
	surv_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	surv_sprite.texture = load(ART_SURV)
	surv_sprite.position = Vector2(512, 248)
	surv_sprite.scale = Vector2(0.2, 0.2)
	surv_sprite.z_index = 2
	root.add_child(surv_sprite)
	surv_sprite.owner = root

	# Signs overlays — text plates plus target glyphs from the right of signs.png
	_add_sign(root, "SignCargo", Rect2(2, 4, 52, 24), Vector2(80, 300))
	_add_sign(root, "SignSeal", Rect2(58, 4, 60, 24), Vector2(96, 88))
	_add_sign(root, "SignAudit", Rect2(122, 4, 40, 24), Vector2(496, 72))
	_add_sign(root, "SignExit", Rect2(166, 4, 32, 24), Vector2(560, 320))
	_add_sign(root, "IconWarn", Rect2(234, 8, 14, 10), Vector2(128, 80), Vector2(2, 2))
	_add_sign(root, "IconTerm", Rect2(204, 6, 16, 18), Vector2(528, 68), Vector2(2, 2))
	_add_sign(root, "IconCam", Rect2(220, 10, 15, 13), Vector2(544, 248), Vector2(2, 2))
	_add_sign(root, "IconLeaf", Rect2(247, 10, 8, 8), Vector2(352, 200), Vector2(2, 2))

	# Status lamp visual (default green — tintable later)
	var status_lamp := Sprite2D.new()
	status_lamp.name = "StatusLamp"
	status_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	status_lamp.texture = _make_atlas_tex(ART_TILES, Rect2(208, 16, 16, 16))  # tile 29 = (13,1)
	# tile 29: 29%16=13, 29/16=1 -> pixel (208, 16)
	status_lamp.position = Vector2(112, 104)
	status_lamp.modulate = Color(0.45, 1.0, 0.55, 1.0)
	status_lamp.z_index = 3
	root.add_child(status_lamp)
	status_lamp.owner = root

	# Player spawn marker — replaced with PackedScene instance after save.
	var player_marker := Marker2D.new()
	player_marker.name = "PlayerSpawnMarker"
	player_marker.position = Vector2(64, 288)
	root.add_child(player_marker)
	player_marker.owner = root

	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.position = Vector2(320, 180)
	camera.position_smoothing_enabled = false
	root.add_child(camera)
	camera.owner = root

	var modulate := CanvasModulate.new()
	modulate.name = "CanvasModulate"
	modulate.color = Color(0xB8 / 255.0, 0xC2 / 255.0, 0xD0 / 255.0, 1.0)
	root.add_child(modulate)
	modulate.owner = root

	var light_tex: Texture2D = load(ART_LIGHT)
	var seal_light := PointLight2D.new()
	seal_light.name = "SealLight"
	seal_light.position = Vector2(96, 112)
	seal_light.energy = 0.55
	seal_light.texture_scale = 0.65
	seal_light.color = Color(0x28 / 255.0, 0xD7 / 255.0, 0xD0 / 255.0, 1.0)
	seal_light.texture = light_tex
	root.add_child(seal_light)
	seal_light.owner = root

	var term_light := PointLight2D.new()
	term_light.name = "TerminalLight"
	term_light.position = Vector2(496, 96)
	term_light.energy = 0.45
	term_light.texture_scale = 0.55
	term_light.color = Color(0x28 / 255.0, 0xD7 / 255.0, 0xD0 / 255.0, 1.0)
	term_light.texture = light_tex
	root.add_child(term_light)
	term_light.owner = root

	var status_light := PointLight2D.new()
	status_light.name = "StatusLight"
	status_light.position = Vector2(112, 104)
	status_light.energy = 0.60
	status_light.texture_scale = 0.50
	status_light.color = Color(0x63 / 255.0, 0xA8 / 255.0, 0x5B / 255.0, 1.0)
	status_light.texture = light_tex
	root.add_child(status_light)
	status_light.owner = root

	return root


func _make_anchor(node_name: String, pos: Vector2, target_id: String, shape: Shape2D) -> Area2D:
	var area := Area2D.new()
	area.name = node_name
	area.position = pos
	area.collision_layer = 2
	area.collision_mask = 0
	area.set_meta("target_id", target_id)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	cs.shape = shape
	area.add_child(cs)
	return area


func _add_sign(root: Node2D, node_name: String, region: Rect2, pos: Vector2, spr_scale: Vector2 = Vector2.ONE) -> void:
	var s := Sprite2D.new()
	s.name = node_name
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture = _make_atlas_tex(ART_SIGNS, region)
	s.position = pos
	s.scale = spr_scale
	s.z_index = 3
	root.add_child(s)
	s.owner = root


func _set_owner_recursive(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		_set_owner_recursive(child, owner)


func _ensure_player_sprite() -> Error:
	var packed: PackedScene = load(PLAYER_PATH)
	var player: CharacterBody2D = packed.instantiate()
	if player.get_node_or_null("Sprite2D") != null:
		player.free()
		return OK
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = _make_atlas_tex(ART_WORKER, Rect2(0, 0, 16, 24))
	sprite.position = Vector2(0, -4)
	sprite.z_index = 2
	player.add_child(sprite)
	_set_owner_recursive(player, player)
	var out := PackedScene.new()
	var err := out.pack(player)
	if err != OK:
		return err
	return ResourceSaver.save(out, PLAYER_PATH)


func _reinject_player_instance() -> Error:
	return _rewrite_room_with_player_instance()


func _rewrite_room_with_player_instance() -> Error:
	var path := ProjectSettings.globalize_path(ROOM_PATH)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ERR_FILE_CANT_OPEN
	var text := f.get_as_text()
	f.close()

	# Drop marker node block if present
	var marker_re := RegEx.new()
	marker_re.compile("(?s)\\[node name=\"PlayerSpawnMarker\"[^\\]]*\\](?:\\n(?!\\[node)[^\\n]*)*")
	text = marker_re.sub(text, "", false)

	if text.find('path="res://scenes/player.tscn"') == -1:
		var nl := text.find("\n")
		text = text.insert(nl + 1, '[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="player_scene"]\n')

	if text.find('name="Player"') == -1:
		text += "\n[node name=\"Player\" parent=\".\" instance=ExtResource(\"player_scene\")]\nposition = Vector2(64, 288)\n"

	# Bump load_steps roughly — Godot tolerates higher values; editor will fix.
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return ERR_FILE_CANT_WRITE
	out.store_string(text)
	out.close()
	return OK
