extends SceneTree
## Headless builder: paints scenes/holding_row.tscn for Chapter 3.
## Run: godot --headless --path . --script res://tools/build_holding_row.gd
##
## Block G is one room with a wall down it. The player works the crew side and
## never crosses; the row is on the other side of containment glass, eleven cells
## of which exactly one has its shutter up. The giveaway is structural rather
## than written: the handling rail that moves the stock runs through the
## partition and ends over the plate where the handlers are made to stand.

const TileAtlas := preload("res://tools/tile_atlas.gd")

const TILE := 16
const ART_TILES := "res://assets/art/cargo_tiles.png"
const ART_MARA := "res://assets/art/mara.png"
const ART_CREATURE := "res://assets/art/creature.png"
const ART_LIGHT := "res://assets/art/light_cookie.png"
const ROOM_PATH := "res://scenes/holding_row.tscn"

const WIDTH := 40
const HEIGHT := 23

## The partition. Crew side is west of it, the row is east, and the player never
## reaches the far side.
const PARTITION_X := 23
const GLASS_ROWS := [8, 9, 10, 11, 12, 13]

const REQUIRED_TILES := [
	"BULK_C", "BULK_O", "CABINET", "CONTAIN_GLASS", "CRATE", "FLOOR", "HAZ_H",
	"HAZ_V", "INNER", "LOCKER", "MONITOR_BANK", "MUSTER_PLATE", "OUTER",
	"PEN_FLOOR", "PIPE_H", "PIPE_V", "SEAM_H", "SEAM_V", "STATUS", "TAG_RACK",
	"TERM_BASE", "TERM_SCR", "VENT_A", "VENT_B", "WALL_E", "WALL_N", "WALL_S",
	"WALL_W", "WASH_GRATE",
]

## Containment glass is solid: the player looks, and does not enter. The muster
## plate and the wash grating are floor and stay walkable - they are things done
## to people who are standing on them.
const SOLID_TILE_NAMES := [
	"WALL_N", "WALL_S", "WALL_W", "WALL_E", "INNER", "OUTER",
	"CONTAIN_GLASS", "BULK_C", "CABINET", "LOCKER", "MONITOR_BANK",
	"TERM_BASE", "TERM_SCR", "CRATE",
]

var _atlas := TileAtlas.new()


func _init() -> void:
	if not _may_overwrite(ROOM_PATH):
		quit(1)
		return
	var err := _build()
	if err != OK:
		push_error("build_holding_row failed: %s" % error_string(err))
		quit(1)
	else:
		print("build_holding_row: OK")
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
	for x in range(4, PARTITION_X, 5):
		for y in range(2, HEIGHT - 2):
			_set_cell(layer, x, y, "SEAM_V")
	for y in [5, 16]:
		for x in range(2, PARTITION_X):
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

	# The partition, and the one stretch of it you can see through.
	for y in range(2, HEIGHT - 2):
		_set_cell(layer, PARTITION_X, y, "WALL_E")
	for y in GLASS_ROWS:
		_set_cell(layer, PARTITION_X, y, "CONTAIN_GLASS")

	# The row itself. Unreachable by design.
	_fill_rect(layer, PARTITION_X + 1, 2, WIDTH - 2, HEIGHT - 2, "PEN_FLOOR")
	# Eleven cells, not one long run: horizontal partitions between them and a
	# vertical divider through each, so the row reads as a row.
	for y in range(2, HEIGHT - 2, 4):
		for x in range(PARTITION_X + 1, WIDTH - 2):
			_set_cell(layer, x, y, "WALL_E")
	for x in [PARTITION_X + 6, PARTITION_X + 11]:
		for y in range(2, HEIGHT - 2):
			_set_cell(layer, x, y, "WALL_E")
	# Cell 7 is the one on its service cycle, so its face is open to the glass.
	for y in GLASS_ROWS:
		_set_cell(layer, PARTITION_X + 1, y, "PEN_FLOOR")
	for x in range(PARTITION_X + 1, PARTITION_X + 6):
		_set_cell(layer, x, 10, "PEN_FLOOR")
		_set_cell(layer, x, 11, "PEN_FLOOR")

	for x in range(3, 8):
		_set_cell(layer, x, HEIGHT - 3, "HAZ_H")
	for y in GLASS_ROWS:
		_set_cell(layer, PARTITION_X - 1, y, "HAZ_V")


func _paint_fittings(layer: TileMapLayer) -> void:
	# Clearance console, north-west.
	_set_cell(layer, 3, 3, "TERM_BASE")
	_set_cell(layer, 4, 3, "TERM_SCR")
	# Transfer terminal and its cold-line hatch, west wall.
	_set_cell(layer, 3, 8, "TERM_BASE")
	_set_cell(layer, 4, 8, "TERM_SCR")
	_set_cell(layer, 3, 9, "CABINET")
	# Cold archive index, south-west.
	_set_cell(layer, 4, 18, "TERM_BASE")
	_set_cell(layer, 5, 18, "TERM_SCR")
	# Surveillance alcove, north. One panel of the bank is dark.
	for x in range(16, 20):
		_set_cell(layer, x, 2, "MONITOR_BANK")
	# The crew listing terminal and the galley notice.
	_set_cell(layer, 19, 20, "TERM_BASE")
	_set_cell(layer, 20, 20, "TERM_SCR")
	_set_cell(layer, 13, 2, "TAG_RACK")
	# Eight lockers, and the gowning bench in front of them.
	for x in range(8, 12):
		_set_cell(layer, x, 20, "LOCKER")
	# Decontamination: one pit, one drain, both sides of the partition.
	_fill_rect(layer, 20, 14, 23, 16, "WASH_GRATE")
	# The muster plate, under the end of the handling rail.
	_fill_rect(layer, 17, 10, 20, 12, "MUSTER_PLATE")
	# Ring lock and its board, south-west.
	_set_cell(layer, 2, 20, "BULK_C")
	_set_cell(layer, 2, 19, "BULK_O")
	_set_cell(layer, 3, 20, "STATUS")
	# Services.
	for x in range(5, PARTITION_X):
		_set_cell(layer, x, 2, "PIPE_H")
	for y in range(6, 14):
		_set_cell(layer, 2, y, "PIPE_V")
	for cell in [Vector2i(11, 6), Vector2i(12, 6), Vector2i(15, 17), Vector2i(16, 17)]:
		_set_cell(layer, cell.x, cell.y, "VENT_A" if cell.x % 2 == 0 else "VENT_B")
	for cell in [Vector2i(7, 12), Vector2i(14, 19), Vector2i(21, 3), Vector2i(6, 6),
			Vector2i(15, 8), Vector2i(11, 15), Vector2i(20, 7), Vector2i(9, 3)]:
		_set_cell(layer, cell.x, cell.y, "CRATE")
	# Second monitor bank and a spare rack: the alcove is a working desk, not a prop.
	for x in range(16, 19):
		_set_cell(layer, x, 6, "MONITOR_BANK")
	_set_cell(layer, 21, 13, "TAG_RACK")
	_set_cell(layer, 21, 17, "CABINET")
	for x in range(6, 16):
		_set_cell(layer, x, 13, "PIPE_H")
	for y in range(3, 9):
		_set_cell(layer, 12, y, "PIPE_V")
	for cell in [Vector2i(4, 15), Vector2i(5, 15), Vector2i(18, 18), Vector2i(19, 18)]:
		_set_cell(layer, cell.x, cell.y, "VENT_A" if cell.x % 2 == 0 else "VENT_B")
	# Gowning benches in front of the lockers.
	for x in range(8, 12):
		_set_cell(layer, x, 18, "MUSTER_PLATE")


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
	root.name = "HoldingRow"

	var floor_layer := _make_layer(root, "FloorAndWalls", tileset)
	_paint_structure(floor_layer)

	var fittings := _make_layer(root, "Fittings", tileset)
	_paint_fittings(fittings)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(24, 24)
	var anchors := Node2D.new()
	anchors.name = "InteractionAnchors"
	root.add_child(anchors)
	anchors.owner = root

	# Costed actions.
	_add_anchor(root, anchors, "ClearanceConsole", Vector2i(4, 4), "clearance_console", shape)
	_add_anchor(root, anchors, "TransferTerminal", Vector2i(4, 9), "transfer_terminal", shape)
	_add_anchor(root, anchors, "CellSeven", Vector2i(PARTITION_X - 1, 10), "cell_seven", shape)
	_add_anchor(root, anchors, "ArchiveIndex", Vector2i(5, 17), "archive_index", shape)
	_add_anchor(root, anchors, "Holm", Vector2i(18, 3), "holm", shape)
	# Free to read. Movement and reading cost nothing, and until this chapter the
	# game promised that and gave the player nothing to read.
	_add_anchor(root, anchors, "RowBoard", Vector2i(4, 20), "row_board", shape)
	_add_anchor(root, anchors, "LockerRow", Vector2i(9, 19), "locker_row", shape)
	_add_anchor(root, anchors, "RationNotice", Vector2i(13, 3), "ration_notice", shape)
	_add_anchor(root, anchors, "CrewListing", Vector2i(19, 19), "crew_listing", shape)

	# Holm at the surveillance desk, tinted to a technician's jacket.
	var holm := AnimatedSprite2D.new()
	holm.name = "HolmSprite"
	holm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holm.position = Vector2(18 * TILE + 8, 3 * TILE - 4)
	holm.z_index = 2
	holm.modulate = Color(0x6B / 255.0, 0x7A / 255.0, 0x8C / 255.0, 1.0)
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
	holm.sprite_frames = frames
	holm.autoplay = "idle_s"
	root.add_child(holm)
	holm.owner = root

	# DV-4. The only engineered organism the game shows directly; the other ten
	# cells reach the player as a mass figure and a sound.
	var creature := AnimatedSprite2D.new()
	creature.name = "DV4"
	creature.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	creature.position = Vector2((PARTITION_X + 2) * TILE + 8, 11 * TILE)
	creature.z_index = 2
	var creature_frames := SpriteFrames.new()
	creature_frames.add_animation("browse")
	creature_frames.set_animation_speed("browse", 1.6)
	creature_frames.set_animation_loop("browse", true)
	var creature_tex: Texture2D = load(ART_CREATURE)
	for region in [Rect2(0, 0, 32, 48), Rect2(32, 0, 32, 48)]:
		var creature_atlas := AtlasTexture.new()
		creature_atlas.atlas = creature_tex
		creature_atlas.region = region
		creature_atlas.filter_clip = true
		creature_frames.add_frame("browse", creature_atlas)
	creature.sprite_frames = creature_frames
	creature.autoplay = "browse"
	root.add_child(creature)
	creature.owner = root

	var player_marker := Marker2D.new()
	player_marker.name = "PlayerSpawnMarker"
	player_marker.position = Vector2(5 * TILE, 20 * TILE)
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
	# Colder than either previous room. Nothing in here is being grown.
	modulate.color = Color(0xAC / 255.0, 0xB6 / 255.0, 0xC6 / 255.0, 1.0)
	root.add_child(modulate)
	modulate.owner = root

	_add_light(root, "CellLight", Vector2(PARTITION_X * TILE + 8, 10 * TILE + 8),
		Color(0x28 / 255.0, 0xD7 / 255.0, 0xD0 / 255.0, 1.0), 0.50, 0.65)
	_add_light(root, "AlcoveLight", Vector2(18 * TILE, 3 * TILE),
		Color(0x28 / 255.0, 0xD7 / 255.0, 0xD0 / 255.0, 1.0), 0.40, 0.55)
	_add_light(root, "MusterLight", Vector2(18 * TILE + 8, 11 * TILE),
		Color(0xF2 / 255.0, 0xA9 / 255.0, 0x3B / 255.0, 1.0), 0.35, 0.60)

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
			+ "position = Vector2(%d, %d)\n" % [5 * TILE, 20 * TILE]
		)

	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return ERR_FILE_CANT_WRITE
	out.store_string(text)
	out.close()
	return OK
