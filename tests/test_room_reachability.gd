extends RefCounted

## Guards the room against the worst edit anyone can make to it: walling an
## interaction anchor off. Pure tile data, no physics, so it runs in the headless
## harness. If this fails, the chapter is unwinnable.

const ROOM_PATH := "res://scenes/cargo_room.tscn"


func run(a) -> void:
	var room: Node2D = (load(ROOM_PATH) as PackedScene).instantiate()
	var solid := {}
	var bounds := Rect2i()
	var first := true
	var layer_count := 0
	for child in room.get_children():
		if not (child is TileMapLayer):
			continue
		layer_count += 1
		for cell in child.get_used_cells():
			if first:
				bounds = Rect2i(cell, Vector2i.ONE)
				first = false
			else:
				bounds = bounds.expand(cell)
			var data: TileData = child.get_cell_tile_data(cell)
			if data != null and data.get_collision_polygons_count(0) > 0:
				solid[cell] = true

	a.is_true(layer_count > 0, "Cargo room should expose tile map layers")
	a.is_true(solid.size() > 0, "Cargo room must declare solid tiles or the player leaves the map")

	var player: Node2D = room.get_node_or_null("Player")
	a.is_true(player != null, "Cargo room should contain the Player instance")
	var spawn := _tile_of(player.position)
	a.is_true(not solid.has(spawn), "Player must not spawn inside a solid tile")

	var reachable := _flood(spawn, solid, bounds)
	a.is_true(
		not reachable.has(Vector2i(bounds.position.x - 1, bounds.position.y - 1)),
		"Walkable space must not leak outside the room bounds"
	)

	var anchors: Node = room.get_node_or_null("InteractionAnchors")
	a.is_true(anchors != null, "Cargo room should contain InteractionAnchors")
	var checked := 0
	for anchor in anchors.get_children():
		var target_id := "anchor"
		if anchor.has_meta("target_id"):
			target_id = String(anchor.get_meta("target_id"))
		var tile := _tile_of(anchor.position)
		var adjacent := false
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				if reachable.has(tile + Vector2i(dx, dy)):
					adjacent = true
		a.is_true(adjacent, "Anchor '%s' must be reachable from the player spawn" % target_id)
		checked += 1
	a.equals(checked, 4, "Chapter 1 should expose four world interaction anchors")
	room.free()


func _tile_of(position: Vector2) -> Vector2i:
	return Vector2i(int(position.x) / 16, int(position.y) / 16)


func _flood(start: Vector2i, solid: Dictionary, bounds: Rect2i) -> Dictionary:
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_back()
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + step
			if seen.has(nxt) or solid.has(nxt) or not bounds.has_point(nxt):
				continue
			seen[nxt] = true
			queue.append(nxt)
	return seen
