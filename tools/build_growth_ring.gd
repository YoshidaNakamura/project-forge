extends SceneTree
## Headless builder: paints scenes/growth_ring.tscn for Chapter 2.
## Run: godot --headless --path . --script res://tools/build_growth_ring.gd
##
## The room is the argument. Bank A (north) is the certified food line and it is
## dying along a ruled vertical front; Bank B (south) is the SG-2 stock and it is
## solid corner to corner. The root mat crosses the boundary aisle west of the
## front, against the drain fall and against the air. A player who walks the
## aisle can see the answer before they can prove it.

const TileAtlas := preload("res://tools/tile_atlas.gd")

const TILE := 16
const ART_TILES := "res://assets/art/cargo_tiles.png"
const ART_MARA := "res://assets/art/mara.png"
const ART_LIGHT := "res://assets/art/light_cookie.png"
const ROOM_PATH := "res://scenes/growth_ring.tscn"

const WIDTH := 40
const HEIGHT := 23

## The die-off front. West of this column the food line is gone; east of it the
## crop is still standing. Everything about the room's layout hangs off it.
const FRONT_X := 19

## Columns kept clear of trays so the player can cross between the banks.
const CROSS_AISLES := [8, 9, 19, 20, 30, 31]

const BANK_A_ROWS := [4, 6, 8]
const BANK_B_ROWS := [13, 15, 17]

const REQUIRED_TILES := [
	"BULK_C", "BULK_O", "CABINET", "CRATE", "FLOOR", "HAZ_H", "HAZ_V", "INNER",
	"MAT_EDGE", "OUTER", "PIPE_DOSED_H", "PIPE_EL", "PIPE_H", "PIPE_RAW_V",
	"PIPE_V", "PLUG_TRAY", "ROOT_MAT", "SEAM_H", "SEAM_V", "STAR", "STATUS",
	"TAG_RACK", "TERM_BASE", "TERM_SCR", "TRAY_BOWED", "TRAY_DEAD",
	"TRAY_HEALTHY", "TRAY_SG2", "VENT_A", "VENT_B", "WALL_E", "WALL_N",
	"WALL_S", "WALL_W", "WINDOW",
]

## Trays, terminals and the sample cabinet block movement. The root mat and the
## front tile do NOT: the aisle has to stay walkable end to end or the chapter
## cannot be finished. tests/test_room_reachability.gd enforces that.
const SOLID_TILE_NAMES := [
	"WALL_N", "WALL_S", "WALL_W", "WALL_E", "INNER", "OUTER",
	"WINDOW", "STAR", "BULK_C", "CABINET",
	"TERM_BASE", "TERM_SCR", "CRATE",
	"TRAY_HEALTHY", "TRAY_DEAD", "TRAY_SG2", "TRAY_BOWED", "PLUG_TRAY",
]

var _atlas := TileAtlas.new()


func _init() -> void:
	if not _may_overwrite(ROOM_PATH):
		quit(1)
		return
	var err := _build()
	if err != OK:
		push_error("build_growth_ring failed: %s" % error_string(err))
		quit(1)
	else:
		print("build_growth_ring: OK")
		quit(0)

## The painted rooms are the source of truth now (studio review, BUG-01).
## Everything a painted room carries - its backdrop, lights, landmarks,
## mounted signs and screens, the frame_rect on every anchor - lives only in
## the scene; this builder knows none of it and rebuilds from scratch. So it
## will not run over a painted room unless asked to: -- --overwrite.
func _may_overwrite(path: String) -> bool:
	if "--overwrite" in OS.get_cmdline_user_args():
		return true
	if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).contains('[node name="Backdrop"'):
		push_error("%s is a painted room and the scene is its source of truth; this builder would replace it with the unpainted room. Pass -- --overwrite to do that anyway." % path)
		return false
	return true


func _build() -> Error:
	var manifest_err: Error = _atlas.load_manifest(REQUIRED_TILES)
	if manifest_err != OK:
		return manifest_err

	var tileset := _atlas.make_tileset(ART_TILES, SOLID_TILE_NAMES)
	var room := _make_room(tileset)
	var packed := PackedScene.new()
	var pack_err := packed.pack(room)
	if pack_err != OK:
		return pack_err
	var save_err := ResourceSaver.save(packed, ROOM_PATH)
	if save_err != OK:
		return save_err
	return _rewrite_room_with_player_instance()


func _set_cell(layer: TileMapLayer, x: int, y: int, tile_name: String) -> void:
	var coords := _atlas.coords_of(tile_name)
	if coords.x < 0:
		return
	layer.set_cell(Vector2i(x, y), 0, coords)


func _fill_rect(layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int, tile_name: String) -> void:
	for y in range(y0, y1):
		for x in range(x0, x1):
			_set_cell(layer, x, y, tile_name)


func _make_layer(root: Node2D, layer_name: String, tileset: TileSet) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tileset
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(layer)
	layer.owner = root
	return layer


func _paint_structure(layer: TileMapLayer) -> void:
	_fill_rect(layer, 0, 0, WIDTH, HEIGHT, "FLOOR")
	# Plating seams, skipped where the banks will sit so the trays read cleanly.
	for x in range(3, WIDTH - 4, 5):
		for y in range(2, HEIGHT - 2):
			_set_cell(layer, x, y, "SEAM_V")
	for y in [3, 12, 19]:
		for x in range(2, WIDTH - 2):
			_set_cell(layer, x, y, "SEAM_H")

	for x in range(0, WIDTH):
		_set_cell(layer, x, 0, "WALL_N")
		_set_cell(layer, x, 1, "WALL_N")
		_set_cell(layer, x, HEIGHT - 2, "WALL_S")
		_set_cell(layer, x, HEIGHT - 1, "WALL_S")
	for y in range(0, HEIGHT):
		_set_cell(layer, 0, y, "WALL_W")
		_set_cell(layer, 1, y, "WALL_W")
		_set_cell(layer, WIDTH - 2, y, "WALL_E")
		_set_cell(layer, WIDTH - 1, y, "WALL_E")
	_set_cell(layer, 0, 0, "INNER")
	_set_cell(layer, WIDTH - 1, 0, "OUTER")
	_set_cell(layer, 0, HEIGHT - 1, "OUTER")
	_set_cell(layer, WIDTH - 1, HEIGHT - 1, "INNER")

	# East observation band - the ark is still outside.
	for y in range(2, HEIGHT - 2):
		_set_cell(layer, WIDTH - 4, y, "WINDOW")
		_set_cell(layer, WIDTH - 3, y, "STAR")

	# Hazard ticks at the ring lock and along the front.
	for x in range(3, 7):
		_set_cell(layer, x, 20, "HAZ_H")
	for y in range(10, 12):
		_set_cell(layer, FRONT_X + 1, y, "HAZ_V")


func _paint_banks(layer: TileMapLayer) -> void:
	# Bank A: the certified food line, dying west of the front.
	for row in BANK_A_ROWS:
		for x in range(3, 35):
			if x in CROSS_AISLES:
				continue
			var dead := x < FRONT_X
			# The back row has held on further west than the rows nearer the aisle.
			if row == 4 and x >= 12:
				dead = false
			_set_cell(layer, x, row, "TRAY_DEAD" if dead else "TRAY_HEALTHY")
	# Replant plugs set right at the front. Nothing germinated in them.
	_set_cell(layer, 16, 8, "PLUG_TRAY")
	_set_cell(layer, 17, 8, "PLUG_TRAY")

	# Bank B: SG-2, solid corner to corner, pushing its own trays out of true.
	for row in BANK_B_ROWS:
		for x in range(3, 35):
			if x in CROSS_AISLES:
				continue
			_set_cell(layer, x, row, "TRAY_SG2")
	for cell in [Vector2i(6, 13), Vector2i(14, 15), Vector2i(24, 13), Vector2i(27, 17)]:
		_set_cell(layer, cell.x, cell.y, "TRAY_BOWED")


func _paint_front(layer: TileMapLayer) -> void:
	# The boundary aisle, and the root mat that has crossed it. West of FRONT_X
	# the mat is continuous; at FRONT_X it stops on a ruled line; east of it the
	# deck is bare. The mat also creeps north into the Bank A aisle it has taken.
	for y in [9, 10, 11, 12]:
		for x in range(2, FRONT_X):
			_set_cell(layer, x, y, "ROOT_MAT")
		_set_cell(layer, FRONT_X, y, "MAT_EDGE")
	# Deeper penetration in the west, where the front has been longest.
	for y in [5, 7]:
		for x in range(2, 12):
			_set_cell(layer, x, y, "ROOT_MAT")
	_set_cell(layer, 12, 5, "MAT_EDGE")
	_set_cell(layer, 12, 7, "MAT_EDGE")


func _paint_services(layer: TileMapLayer) -> void:
	# Bank A feed: dosed and dyed, running along the north service lane.
	for x in range(4, 35):
		_set_cell(layer, x, 2, "PIPE_DOSED_H")
	# Bank B feed: raw reclaim off a bypass, cold enough to sweat, running south.
	for y in range(11, 20):
		_set_cell(layer, 2, y, "PIPE_RAW_V")
	_set_cell(layer, 2, 20, "PIPE_EL")
	for x in range(3, 9):
		_set_cell(layer, x, 20, "PIPE_H")

	for cell in [Vector2i(22, 12), Vector2i(23, 12), Vector2i(10, 18), Vector2i(11, 18)]:
		_set_cell(layer, cell.x, cell.y, "VENT_A" if cell.x % 2 == 0 else "VENT_B")

	# Dosing manifold, west end of the boundary aisle.
	_set_cell(layer, 2, 8, "TERM_BASE")
	_set_cell(layer, 3, 8, "TERM_SCR")
	# Sample bay, north-east.
	_set_cell(layer, 33, 2, "CABINET")
	_set_cell(layer, 34, 2, "CABINET")
	_set_cell(layer, 34, 3, "TAG_RACK")
	# Index terminal, south-east.
	_set_cell(layer, 33, 20, "TERM_BASE")
	_set_cell(layer, 34, 20, "TERM_SCR")
	# Ring lock, south-west.
	_set_cell(layer, 2, 19, "BULK_C")
	_set_cell(layer, 2, 18, "BULK_O")
	_set_cell(layer, 3, 19, "STATUS")
	# A little dressing so the ring is not bare.
	for cell in [Vector2i(7, 20), Vector2i(28, 19), Vector2i(21, 20)]:
		_set_cell(layer, cell.x, cell.y, "CRATE")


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


func _add_anchor(root: Node2D, parent: Node2D, node_name: String, tile: Vector2i, target_id: String, shape: Shape2D) -> void:
	var pos := Vector2(tile.x * TILE + TILE / 2.0, tile.y * TILE + TILE / 2.0)
	var anchor := _make_anchor(node_name, pos, target_id, shape)
	parent.add_child(anchor)
	anchor.owner = root
	anchor.get_child(0).owner = root


func _add_light(root: Node2D, node_name: String, pos: Vector2, colour: Color, energy: float, light_scale: float) -> void:
	var light := PointLight2D.new()
	light.name = node_name
	light.position = pos
	light.energy = energy
	light.texture_scale = light_scale
	light.color = colour
	light.texture = load(ART_LIGHT)
	root.add_child(light)
	light.owner = root


func _make_room(tileset: TileSet) -> Node2D:
	var root := Node2D.new()
	root.name = "GrowthRing"

	var floor_layer := _make_layer(root, "FloorAndWalls", tileset)
	_paint_structure(floor_layer)
	_paint_front(floor_layer)

	var bank_layer := _make_layer(root, "Banks", tileset)
	_paint_banks(bank_layer)

	var service_layer := _make_layer(root, "Services", tileset)
	_paint_services(service_layer)

	# Interaction anchors. Each sits on a walkable tile beside the thing it names.
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24, 24)
	var anchors := Node2D.new()
	anchors.name = "InteractionAnchors"
	root.add_child(anchors)
	anchors.owner = root

	_add_anchor(root, anchors, "DosingManifold", Vector2i(3, 9), "dosing_manifold", shape)
	_add_anchor(root, anchors, "BoundaryAisle", Vector2i(FRONT_X, 10), "boundary_aisle", shape)
	_add_anchor(root, anchors, "Rask", Vector2i(30, 14), "rask", shape)
	_add_anchor(root, anchors, "IndexTerminal", Vector2i(33, 19), "index_terminal", shape)
	_add_anchor(root, anchors, "SampleBay", Vector2i(33, 3), "sample_bay", shape)

	# Rask at their bench. Reuses the existing character sheet, tinted to a lab coat
	# so they read as a different person from Chapter 1's cargo worker.
	var rask := AnimatedSprite2D.new()
	rask.name = "RaskSprite"
	rask.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rask.position = Vector2(30 * TILE + 8, 14 * TILE - 4)
	rask.z_index = 2
	rask.modulate = Color(0xD7 / 255.0, 0xD2 / 255.0, 0xBA / 255.0, 1.0)
	var frames := SpriteFrames.new()
	frames.add_animation("idle_s")
	frames.set_animation_speed("idle_s", 2.0)
	frames.set_animation_loop("idle_s", true)
	var tex: Texture2D = load(ART_MARA)
	for region in [Rect2(128, 0, 32, 48), Rect2(0, 48, 32, 48)]:
		var atlas_tex := AtlasTexture.new()
		atlas_tex.atlas = tex
		atlas_tex.region = region
		atlas_tex.filter_clip = true
		frames.add_frame("idle_s", atlas_tex)
	rask.sprite_frames = frames
	rask.autoplay = "idle_s"
	root.add_child(rask)
	rask.owner = root

	var player_marker := Marker2D.new()
	player_marker.name = "PlayerSpawnMarker"
	player_marker.position = Vector2(4 * TILE, 19 * TILE)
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
	# Grow lights: a shade warmer and greener than the cargo bay.
	modulate.color = Color(0xC0 / 255.0, 0xC8 / 255.0, 0xC4 / 255.0, 1.0)
	root.add_child(modulate)
	modulate.owner = root

	_add_light(root, "GrowLightWest", Vector2(9 * TILE, 6 * TILE),
		Color(0x63 / 255.0, 0xA8 / 255.0, 0x5B / 255.0, 1.0), 0.40, 0.70)
	_add_light(root, "GrowLightEast", Vector2(27 * TILE, 6 * TILE),
		Color(0x63 / 255.0, 0xA8 / 255.0, 0x5B / 255.0, 1.0), 0.55, 0.70)
	_add_light(root, "IndexLight", Vector2(33 * TILE + 8, 20 * TILE),
		Color(0x28 / 255.0, 0xD7 / 255.0, 0xD0 / 255.0, 1.0), 0.45, 0.55)

	return root


func _rewrite_room_with_player_instance() -> Error:
	var path := ProjectSettings.globalize_path(ROOM_PATH)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ERR_FILE_CANT_OPEN
	var text := f.get_as_text()
	f.close()

	var marker_re := RegEx.new()
	marker_re.compile("(?s)\\[node name=\"PlayerSpawnMarker\"[^\\]]*\\](?:\\n(?!\\[node)[^\\n]*)*")
	text = marker_re.sub(text, "", false)

	if text.find('path="res://scenes/player.tscn"') == -1:
		var nl := text.find("\n")
		text = text.insert(
			nl + 1,
			'[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="player_scene"]\n'
		)

	if text.find('name="Player"') == -1:
		text += (
			"\n[node name=\"Player\" parent=\".\" instance=ExtResource(\"player_scene\")]\n"
			+ "position = Vector2(%d, %d)\n" % [4 * TILE, 19 * TILE]
		)

	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return ERR_FILE_CANT_WRITE
	out.store_string(text)
	out.close()
	return OK
