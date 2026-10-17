extends RefCounted

## Guards every shipped room against the worst edit anyone can make to one:
## walling an interaction anchor off. Pure tile data, no physics, so it runs in
## the headless harness. If this fails, a chapter is unwinnable.
##
## Rooms are discovered from the chapter list rather than hardcoded, so a new
## chapter is covered the moment it is registered.

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const CHAPTER_LIST_PATH := "res://content/chapters.json"
const TILE := 16


func run(a) -> void:
	var rooms := _rooms_from_chapters()
	a.is_true(not rooms.is_empty(), "Chapter list should name at least one room scene")
	for entry in rooms:
		_check_room(a, String(entry["chapter"]), String(entry["room"]))


func _rooms_from_chapters() -> Array:
	var rooms: Array = []
	if not FileAccess.file_exists(CHAPTER_LIST_PATH):
		return rooms
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTER_LIST_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return rooms
	for path in (parsed as Dictionary).get("chapters", []):
		var loaded: Dictionary = ContentLoader.load_chapter(String(path))
		if not loaded.get("ok", false):
			continue
		var chapter: Dictionary = loaded["value"]
		var room := String(chapter.get("room_scene", ""))
		if not room.is_empty():
			rooms.append({"chapter": String(chapter.get("id", "?")), "room": room})
	return rooms


func _check_room(a, chapter_id: String, room_path: String) -> void:
	if not ResourceLoader.exists(room_path):
		a.is_true(false, "Chapter '%s' names a room that does not exist: %s" % [chapter_id, room_path])
		return

	var room: Node2D = (load(room_path) as PackedScene).instantiate()
	var solid := {}
	var bounds := Rect2i()
	var first := true
	var layer_count := 0
	# A cell naming a tile its atlas has not got draws nothing and blocks
	# nothing, and logged the suite's one real engine error (R4-26: Bay C's
	# MachineryAndGreenery (31, 18), atlas (8, 3)).
	var missing: Array[String] = []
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
			if data == null:
				missing.append("%s %s" % [child.name, cell])
			elif data.get_collision_polygons_count(0) > 0:
				solid[cell] = true

	a.is_true(layer_count > 0, "%s: room should expose tile map layers" % chapter_id)
	a.equals(missing, [] as Array[String], "%s: every painted cell names a tile its atlas has" % chapter_id)
	a.is_true(
		solid.size() > 0,
		"%s: room must declare solid tiles or the player leaves the map" % chapter_id
	)

	var player: Node2D = room.get_node_or_null("Player")
	a.is_true(player != null, "%s: room should contain the Player instance" % chapter_id)
	if player == null:
		room.free()
		return

	var spawn := _tile_of(player.position)
	a.is_true(not solid.has(spawn), "%s: player must not spawn inside a solid tile" % chapter_id)

	var reachable := _flood(spawn, solid, bounds)
	a.is_true(
		not reachable.has(Vector2i(bounds.position.x - 1, bounds.position.y - 1)),
		"%s: walkable space must not leak outside the room bounds" % chapter_id
	)

	var anchors: Node = room.get_node_or_null("InteractionAnchors")
	a.is_true(anchors != null, "%s: room should contain InteractionAnchors" % chapter_id)
	if anchors == null:
		room.free()
		return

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
		a.is_true(
			adjacent,
			"%s: anchor '%s' must be reachable from the player spawn" % [chapter_id, target_id]
		)
		checked += 1
	a.is_true(checked > 0, "%s: room should expose at least one interaction anchor" % chapter_id)
	room.free()


func _tile_of(position: Vector2) -> Vector2i:
	return Vector2i(int(position.x) / TILE, int(position.y) / TILE)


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
