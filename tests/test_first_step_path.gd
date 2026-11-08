extends RefCounted

## Shift one's first step, one key away (teardown 85, fault 4; build 68).
##
## The stranger-eye review of build 64 took 17 presses to its first COMMIT:
## after the briefing the player stood under a dark crate, and up was
## blocked. The brief: from where shift one starts, holding up alone walks
## to seal C-17 - the column straight up from the start to the seal is free
## of every solid tile, and ends at the seal.

const ROOM := "res://scenes/cargo_room.tscn"
## The player's body is a capsule about 10 px wide; the column checked is a
## little wider.
const HALF_WIDTH := 6.0


func run(a) -> void:
	var room: Node2D = (load(ROOM) as PackedScene).instantiate()
	var player := room.get_node("Player") as Node2D
	var seal := room.get_node("InteractionAnchors/SealC17") as Node2D
	var start := player.position
	a.is_true(absf(start.x - seal.position.x) <= 12.0,
		"Shift one starts in line with seal C-17 (start x %d, seal x %d)" % [int(start.x), int(seal.position.x)])
	var blocked := []
	for layer in room.get_children():
		if not layer is TileMapLayer:
			continue
		var tiles := layer as TileMapLayer
		for cell in tiles.get_used_cells():
			var data := tiles.get_cell_tile_data(cell)
			if data == null or data.get_collision_polygons_count(0) == 0:
				continue
			var box := Rect2(Vector2(cell) * 16.0, Vector2(16, 16))
			var column := Rect2(start.x - HALF_WIDTH, seal.position.y, HALF_WIDTH * 2.0, start.y - seal.position.y)
			# The seal's own console stands at the top of the column, where
			# the walk ends: anything wholly above the seal's anchor is not
			# in the way.
			if box.intersects(column) and box.end.y > seal.position.y + 8.0:
				blocked.append("%s %s" % [tiles.name, str(cell)])
	a.equals(blocked, [], "Nothing solid stands between shift one's start and seal C-17")
	room.free()
