extends RefCounted

## Shift one's bay, read by a stranger (teardown 85, fault 5; build 68).
##
## The stranger-eye review of build 64 walked into the bay's dark props and
## lost the player under the gantry crane:
## - the gantry draws over the player, so under its end truck only the head
##   showed;
## - a console at the top of the left corridor, at a dead end, carried a
##   status lamp and read as a terminal; nothing there answers.
##
## These tests hold the fix to the brief: the player stays in sight under
## the crane, and the dead-end console carries no light.

const ROOM := "res://scenes/cargo_room.tscn"
const BACKDROP := "res://assets/art/backdrops/cargo_backdrop.png"
## The dead-end console's cell (16-px tiles), and the bay's steel ramp: the
## console's paint stays on it, no warm or lit texel left (tools/palette.py).
const QUIET_CELL := Vector2i(2, 12)


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_the_gantry_lets_the_player_be_seen(a, tree)
	_test_the_dead_end_console_carries_no_light(a)
	_test_what_blocks_the_way_stands_out_from_the_deck(a)


## Under the crane the player is seen: the gantry fades while the player's
## sprite overlaps it, and is whole again once they step out.
func _test_the_gantry_lets_the_player_be_seen(a, tree: SceneTree) -> void:
	var room: Node2D = (load(ROOM) as PackedScene).instantiate()
	tree.root.add_child(room)
	var gantry = room.get_node_or_null("Gantry")
	var player := room.get_node_or_null("Player") as Node2D
	a.is_true(gantry != null and player != null, "The bay has its gantry and its player")
	if gantry == null or player == null:
		room.queue_free()
		return
	a.is_true(gantry.has_method("covers_player"), "The gantry watches for the player under it")
	a.is_true(gantry.z_index > (player.get_node("Sprite2D") as Sprite2D).z_index,
		"The gantry still draws over the player: it is overhead")
	var rect: Rect2 = gantry.get_global_transform() * gantry.get_rect()
	# Far from the crane: whole.
	player.global_position = Vector2(64, 288)
	gantry.modulate.a = 1.0
	for i in 10:
		gantry.step(0.05)
	a.equals(gantry.modulate.a, 1.0, "Away from the crane the gantry is whole")
	# Standing just south of the end truck, where the review lost the body.
	player.global_position = Vector2(rect.get_center().x, rect.end.y + 8)
	a.is_true(gantry.covers_player(), "A player standing under the end truck is under the gantry")
	for i in 10:
		gantry.step(0.05)
	a.is_true(gantry.modulate.a < 0.5,
		"Under the crane the gantry fades (alpha %.2f), so the player is seen" % gantry.modulate.a)
	# Out again.
	player.global_position = Vector2(64, 288)
	for i in 10:
		gantry.step(0.05)
	a.equals(gantry.modulate.a, 1.0, "Stepping out, the gantry is whole again")
	tree.root.remove_child(room)
	room.free()


## What the player cannot walk through stands out from the deck: across the
## bay, the top edge of every solid prop is lighter than the deck right
## above it by at least MIN_RIM_CONTRAST - a luminance ratio, (rim + 0.05) /
## (deck + 0.05), on linear light. Build 67 measured 1.14, which the review
## walked into; build 68 is drawn to clear 1.4.
const MIN_RIM_CONTRAST := 1.4
const TILES := "res://assets/art/cargo_tiles.png"


func _test_what_blocks_the_way_stands_out_from_the_deck(a) -> void:
	var room: Node = (load(ROOM) as PackedScene).instantiate()
	var paint := (load(BACKDROP) as Texture2D).get_image()
	var atlas := (load(TILES) as Texture2D).get_image()
	if paint.is_compressed():
		paint.decompress()
	if atlas.is_compressed():
		atlas.decompress()
	# Every texel a solid prop stands on, from the tile art's own alpha.
	var footprint := {}
	for layer_name in ["MachineryAndGreenery", "Signage"]:
		var tiles := room.get_node_or_null(layer_name) as TileMapLayer
		if tiles == null:
			continue
		for cell in tiles.get_used_cells():
			var data := tiles.get_cell_tile_data(cell)
			if data == null or data.get_collision_polygons_count(0) == 0:
				continue
			var at := tiles.get_cell_atlas_coords(cell) * 16
			for ty in 16:
				for tx in 16:
					if atlas.get_pixel(at.x + tx, at.y + ty).a >= 0.5:
						footprint[Vector2i(cell.x * 16 + tx, cell.y * 16 + ty)] = true
	room.free()
	var rim_sum := 0.0
	var deck_sum := 0.0
	var count := 0
	for texel in footprint:
		var above: Vector2i = texel + Vector2i(0, -1)
		if footprint.has(above) or above.y < 0:
			continue
		rim_sum += _luma(paint.get_pixel(texel.x * 2, texel.y * 2))
		deck_sum += _luma(paint.get_pixel(above.x * 2, above.y * 2))
		count += 1
	a.is_true(count > 100, "The bay's solid props have top edges to measure (%d)" % count)
	if count == 0:
		return
	var ratio := (rim_sum / count + 0.05) / (deck_sum / count + 0.05)
	a.is_true(ratio >= MIN_RIM_CONTRAST,
		"Solid props' top edges stand out from the deck above them (%.2f, need %.2f)" % [ratio, MIN_RIM_CONTRAST])


func _luma(c: Color) -> float:
	var lin := c.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b


## The console at the top of the left corridor: steel only, no lamp.
func _test_the_dead_end_console_carries_no_light(a) -> void:
	var image := (load(BACKDROP) as Texture2D).get_image()
	a.is_true(image != null, "The bay's backdrop loads")
	if image == null:
		return
	# The backdrop is drawn at half scale: a world texel is 2x2 pixels.
	var warm := 0
	for y in range(QUIET_CELL.y * 16, QUIET_CELL.y * 16 + 16):
		for x in range(QUIET_CELL.x * 16, QUIET_CELL.x * 16 + 16):
			var c := image.get_pixel(x * 2, y * 2)
			# Steel is blue-grey: blue at or above red. A lamp, brass or a warm
			# dot is red above blue.
			if c.r > c.b + 0.02:
				warm += 1
	a.equals(warm, 0, "The dead-end console carries no lamp or warm dot (warm texels)")
