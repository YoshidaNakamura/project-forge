extends RefCounted
## Shared tile-atlas access for room builders.
##
## tools/generate_prototype_art.py owns the order of the tiles it bakes into the
## atlas and publishes that contract as assets/art/tile_manifest.json. Builders
## paint by NAME and look every index up here. No builder may hardcode an atlas
## index or a pixel offset - that is the duplication this file exists to prevent.

const TILE_MANIFEST_PATH := "res://assets/art/tile_manifest.json"

var tiles: Dictionary = {}
var tile_size := 16
var atlas_columns := 16
var tile_count := 0


## Loads and self-checks the manifest. Any problem is fatal: painting from a
## half-known contract is the silent-corruption failure this replaces.
func load_manifest(required_tiles: Array) -> Error:
	if not FileAccess.file_exists(TILE_MANIFEST_PATH):
		push_error(
			"Tile manifest missing at %s. Run: .venv/Scripts/python.exe tools/generate_prototype_art.py"
			% TILE_MANIFEST_PATH
		)
		return ERR_FILE_NOT_FOUND

	var raw := FileAccess.get_file_as_string(TILE_MANIFEST_PATH)
	if raw.is_empty():
		push_error("Tile manifest at %s is empty" % TILE_MANIFEST_PATH)
		return ERR_INVALID_DATA

	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Tile manifest at %s is not a JSON object" % TILE_MANIFEST_PATH)
		return ERR_INVALID_DATA

	var manifest: Dictionary = parsed
	if not manifest.has("tiles") or typeof(manifest["tiles"]) != TYPE_DICTIONARY:
		push_error("Tile manifest at %s has no 'tiles' object" % TILE_MANIFEST_PATH)
		return ERR_INVALID_DATA

	tiles = manifest["tiles"]
	tile_size = int(manifest.get("tile_size", 16))
	atlas_columns = int(manifest.get("atlas_columns", 16))
	tile_count = int(manifest.get("tile_count", tiles.size()))

	if tiles.is_empty():
		push_error("Tile manifest at %s declares no tiles" % TILE_MANIFEST_PATH)
		return ERR_INVALID_DATA

	var missing: Array[String] = []
	for tile_name in required_tiles:
		if not tiles.has(tile_name):
			missing.append(String(tile_name))
	if not missing.is_empty():
		push_error(
			"Tile manifest at %s is missing tiles required by this room: %s"
			% [TILE_MANIFEST_PATH, ", ".join(missing)]
		)
		return ERR_INVALID_DATA

	# The manifest publishes both the index and its derived cell. If a hand-edit
	# ever makes those disagree, stop rather than paint from a contradiction.
	for tile_name in required_tiles:
		var name_string := String(tile_name)
		var index := index_of(name_string)
		if index < 0 or index >= tile_count:
			push_error(
				"Tile '%s' has index %d, outside the manifest's %d tiles"
				% [name_string, index, tile_count]
			)
			return ERR_INVALID_DATA
		var entry: Dictionary = tiles[name_string]
		var declared := Vector2i(int(entry["atlas_x"]), int(entry["atlas_y"]))
		if declared != cell_of(index):
			push_error(
				"Tile '%s' index %d implies cell %s but the manifest says %s"
				% [name_string, index, cell_of(index), declared]
			)
			return ERR_INVALID_DATA

	return OK


func index_of(tile_name: String) -> int:
	if not tiles.has(tile_name):
		push_error(
			"Unknown tile '%s'. Add it to CARGO_TILE_ORDER in tools/generate_prototype_art.py and re-run it."
			% tile_name
		)
		return -1
	return int((tiles[tile_name] as Dictionary)["index"])


func cell_of(index: int) -> Vector2i:
	return Vector2i(index % atlas_columns, index / atlas_columns)


func coords_of(tile_name: String) -> Vector2i:
	var index := index_of(tile_name)
	if index < 0:
		return Vector2i(-1, -1)
	return cell_of(index)


func region_of(tile_name: String) -> Rect2:
	var entry: Variant = tiles.get(tile_name)
	if typeof(entry) != TYPE_DICTIONARY:
		push_error("Unknown tile '%s' requested as a texture region" % tile_name)
		return Rect2()
	var data: Dictionary = entry
	return Rect2(int(data["px_x"]), int(data["px_y"]), tile_size, tile_size)


## Builds a TileSet over the whole atlas, giving each named solid tile a
## full-cell collision polygon on physics layer 0 (collision layer 1, which the
## player body masks).
func make_tileset(texture_path: String, solid_tile_names: Array) -> TileSet:
	var tex: Texture2D = load(texture_path)
	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(tile_size, tile_size)
	for id in range(tile_count):
		var coords := cell_of(id)
		if not source.has_tile(coords):
			source.create_tile(coords)

	var tileset := TileSet.new()
	tileset.add_source(source, 0)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)
	tileset.set_physics_layer_collision_mask(0, 1)

	var half := float(tile_size) / 2.0
	var square := PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])
	for tile_name in solid_tile_names:
		var solid_coords := coords_of(String(tile_name))
		if solid_coords.x < 0:
			continue
		var data := source.get_tile_data(solid_coords, 0)
		if data == null:
			continue
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)
	return tileset
