extends RefCounted

## Guards the tile atlas index contract. tools/generate_prototype_art.py bakes the
## tiles into cargo_tiles.png and emits their names and indices to the manifest;
## tools/build_cargo_room.gd paints by name off that manifest. Nothing else may
## know an index. This test is what makes that single-source claim true: it fails
## if the manifest goes missing, loses a tile the room needs, or stops agreeing
## with the atlas the art generator actually produced.

const MANIFEST_PATH := "res://assets/art/tile_manifest.json"
const ATLAS_PATH := "res://assets/art/cargo_tiles.png"
const BUILDER_PATH := "res://tools/build_cargo_room.gd"


func run(a) -> void:
	a.is_true(
		FileAccess.file_exists(MANIFEST_PATH),
		"tile manifest exists at %s (run tools/generate_prototype_art.py)" % MANIFEST_PATH
	)
	if not FileAccess.file_exists(MANIFEST_PATH):
		return

	var raw := FileAccess.get_file_as_string(MANIFEST_PATH)
	a.is_true(not raw.is_empty(), "tile manifest is not empty")

	var parsed: Variant = JSON.parse_string(raw)
	a.equals(typeof(parsed), TYPE_DICTIONARY, "tile manifest parses as a JSON object")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var manifest: Dictionary = parsed

	for key in ["texture", "tile_size", "atlas_columns", "atlas_rows", "tile_count", "tiles"]:
		a.has_key(manifest, key, "tile manifest declares its atlas geometry")

	var tiles: Dictionary = manifest.get("tiles", {})
	a.is_true(tiles.size() > 0, "tile manifest declares at least one tile")
	if tiles.is_empty():
		return

	var tile_size := int(manifest.get("tile_size", 0))
	var columns := int(manifest.get("atlas_columns", 0))
	var rows := int(manifest.get("atlas_rows", 0))
	var capacity := columns * rows
	a.is_true(tile_size > 0, "tile_size is positive (got %d)" % tile_size)
	a.is_true(columns > 0 and rows > 0, "atlas is %dx%d cells" % [columns, rows])
	a.equals(int(manifest.get("tile_count", -1)), tiles.size(), "tile_count matches the tiles listed")

	_assert_entries_well_formed(a, tiles, tile_size, columns, capacity)
	_assert_matches_atlas_image(a, tile_size, columns, rows)
	_assert_room_builder_needs_are_met(a, tiles)


## Every entry is complete, in range, and its cached coordinates really are the
## ones its index implies — a hand-edited manifest must not pass.
func _assert_entries_well_formed(
	a, tiles: Dictionary, tile_size: int, columns: int, capacity: int
) -> void:
	var seen_indices := {}
	var duplicates: Array[String] = []
	for tile_name in tiles.keys():
		var name_text := String(tile_name)
		var entry: Dictionary = tiles[tile_name]
		for field in ["index", "atlas_x", "atlas_y", "px_x", "px_y"]:
			a.has_key(entry, field, "tile '%s' entry is complete" % name_text)
		if not entry.has("index"):
			continue

		var index := int(entry["index"])
		a.is_true(
			index >= 0 and index < capacity,
			"tile '%s' index %d is inside the %d-cell atlas" % [name_text, index, capacity]
		)
		if seen_indices.has(index):
			duplicates.append(
				"%s and %s both claim index %d" % [String(seen_indices[index]), name_text, index]
			)
		seen_indices[index] = name_text

		a.equals(
			Vector2i(int(entry.get("atlas_x", -1)), int(entry.get("atlas_y", -1))),
			Vector2i(index % columns, index / columns),
			"tile '%s' atlas cell matches its index %d" % [name_text, index]
		)
		a.equals(
			Vector2i(int(entry.get("px_x", -1)), int(entry.get("px_y", -1))),
			Vector2i((index % columns) * tile_size, (index / columns) * tile_size),
			"tile '%s' pixel offset matches its index %d" % [name_text, index]
		)

	a.equals(seen_indices.size(), tiles.size(), "every tile index is unique")
	a.is_true(duplicates.is_empty(), "no duplicate indices: %s" % ", ".join(duplicates))


## The manifest describes a real image, not an imaginary one.
func _assert_matches_atlas_image(a, tile_size: int, columns: int, rows: int) -> void:
	var bytes := FileAccess.get_file_as_bytes(ATLAS_PATH)
	a.is_true(not bytes.is_empty(), "tile atlas readable at %s" % ATLAS_PATH)
	if bytes.is_empty():
		return
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		a.is_true(false, "tile atlas %s decodes as PNG" % ATLAS_PATH)
		return
	a.equals(img.get_width(), columns * tile_size, "manifest atlas width matches cargo_tiles.png")
	a.equals(img.get_height(), rows * tile_size, "manifest atlas height matches cargo_tiles.png")


## Reads the room builder's own tile-name lists (without instantiating it — it is
## a SceneTree that would rebuild the room on .new()) so this check cannot drift
## from what the builder actually paints.
func _assert_room_builder_needs_are_met(a, tiles: Dictionary) -> void:
	var builder := load(BUILDER_PATH)
	a.is_true(builder != null, "room builder script loads at %s" % BUILDER_PATH)
	if builder == null:
		return
	var constants: Dictionary = builder.get_script_constant_map()

	a.has_key(constants, "REQUIRED_TILES", "room builder publishes the tiles it needs")
	a.has_key(constants, "SOLID_TILE_NAMES", "room builder publishes its solid tiles")
	a.equals(
		String(constants.get("TILE_MANIFEST_PATH", "")),
		MANIFEST_PATH,
		"room builder reads the manifest this test checks"
	)

	var required: Array = constants.get("REQUIRED_TILES", [])
	a.is_true(required.size() > 0, "room builder needs at least one tile")
	for tile_name in required:
		a.has_key(tiles, String(tile_name), "manifest covers the tile the room builder paints")

	# Solid tiles are a subset of what the room paints; a name only in this list
	# would silently lose its collision polygon.
	for tile_name in constants.get("SOLID_TILE_NAMES", []):
		a.has_key(tiles, String(tile_name), "manifest covers the solid tile the room declares")
		a.is_true(
			required.has(tile_name),
			"solid tile '%s' is also in REQUIRED_TILES" % String(tile_name)
		)
