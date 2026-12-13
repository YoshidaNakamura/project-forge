extends RefCounted

## Shift one's SEAL C-17 is in reach from every side of the drawn seal the
## player can stand against. Written by Claude (System Asus) on 13/12/2026
## before any fix, from an outside playtest of the web demo (r/browser_gaming
## comment, 13/12 12:05, an AI assistant testing for another dev): "I walked
## right up to the glowing sign from above and pressed E. Nothing happened.
## Coming around to the panel from below gave me the yellow brackets". The
## seal's reach zone is a 24x24 box under the drawn seal; the walkway above
## the seal (tile row y 64-80) is open, and from there E finds nothing.
##
## Same measure as test_terminal_reach.gd (build 105): E reaches a target when
## the worker's InteractionProbe (about a circle of 12.5 px) overlaps the
## anchor's CollisionShape2D. The first anchor the probe enters keeps the focus
## (player_controller.gd, nearby_targets[0]), so the seal's zone must not
## reach the spots where the player stands for the SEAL LAMP.

const ROOM := "res://scenes/cargo_room.tscn"
const TARGET := "seal_c17"
const LAMP := "seal_lamp"
const TOUCH := Vector2(6, 7)
const REACH_R := 12.0
const ANCHOR := Vector2(96, 112)
const FRAME := Rect2(80, 80, 32, 32)
const OLD_ZONE := Rect2(84, 100, 24, 24)
const LAMP_ZONE := Rect2(116, 100, 24, 24)


func _zone_of(area: Area2D) -> Rect2:
	var shape_node := area.get_node("CollisionShape2D") as CollisionShape2D
	var rect_shape := shape_node.shape as RectangleShape2D
	if rect_shape == null:
		return Rect2()
	var centre: Vector2 = area.position + shape_node.position
	return Rect2(centre - rect_shape.size / 2.0, rect_shape.size)


func _reaches(zone: Rect2, p: Vector2) -> bool:
	var nearest := Vector2(clampf(p.x, zone.position.x, zone.end.x), clampf(p.y, zone.position.y, zone.end.y))
	return p.distance_to(nearest) <= REACH_R


func run(a) -> void:
	var room: Node = (load(ROOM) as PackedScene).instantiate()
	var anchors := room.get_node("InteractionAnchors") as Node2D
	var zones := {}
	var seal: Area2D = null
	for area in anchors.get_children():
		if not area is Area2D:
			continue
		var id := String(area.get_meta("target_id", ""))
		zones[id] = _zone_of(area as Area2D)
		if id == TARGET:
			seal = area as Area2D
	a.is_true(seal != null, "the seal is an anchor in the room")
	if seal == null:
		room.free()
		return
	var shape_node := seal.get_node("CollisionShape2D") as CollisionShape2D
	a.is_true(shape_node.shape is RectangleShape2D, "the seal keeps a rectangle zone")
	a.equals(shape_node.scale, Vector2.ONE, "the seal's zone is not scaled")
	a.equals(shape_node.rotation, 0.0, "the seal's zone is not rotated")
	a.equals(seal.position, ANCHOR, "the seal's anchor position has not moved")
	a.equals(seal.get_meta("frame_rect", null), FRAME, "the seal's frame_rect is as it was")
	a.equals(String(seal.get_meta("display_name", "")), "SEAL C-17", "the seal keeps its name")
	a.equals(int(seal.collision_layer), 2, "the seal stays on the probe's layer")
	a.equals(zones.get(LAMP, Rect2()), LAMP_ZONE, "the seal lamp's zone is as it was")
	var zone: Rect2 = zones[TARGET]
	# Every spot on or against the drawn seal is in reach.
	var out_of_reach := 0
	var first := ""
	# No margin on the right: past the seal's own edge (x 112) the player is
	# standing for the lamp (drawn at x 115-127), and the lamp answers there.
	var area_rect := FRAME.grow_individual(TOUCH.x, TOUCH.y, 0.0, TOUCH.y)
	var y := area_rect.position.y
	while y <= area_rect.end.y:
		var x := area_rect.position.x
		while x <= area_rect.end.x:
			if not _reaches(zone, Vector2(x, y)):
				out_of_reach += 1
				if first.is_empty():
					first = str(Vector2(x, y))
			x += 2.0
		y += 2.0
	a.equals(out_of_reach, 0, "every spot on or against the drawn seal is in reach (first out: %s)" % first)
	# The reported spot: on the walkway above the seal, under the glowing sign.
	for p in [Vector2(96, 72), Vector2(84, 73), Vector2(108, 73)]:
		a.is_true(_reaches(zone, p), "standing above the seal at %s reaches it" % p)
	# The spot that works today keeps working.
	a.is_true(_reaches(zone, Vector2(96, 132)), "the spot below the seal still reaches it")
	# Not so large that it reaches across the room.
	var bound := OLD_ZONE.merge(FRAME).grow(4.0)
	a.is_true(bound.encloses(zone), "the seal's zone %s stays within the old zone and the drawn seal (%s)" % [zone, bound])
	for other in zones:
		if other != TARGET:
			a.is_true(not zone.intersects(zones[other]), "the seal's zone does not overlap %s's" % other)
	# Where the player stands for the lamp (its own column, above or below),
	# the seal is not in reach, so the lamp cannot lose the focus to it.
	# Copilot CP-SR1 (13/12): a zone as wide as the drawn seal (to x 112) is in
	# reach all the way down the open column right of the seal, so a player
	# walking down it to the lamp enters the seal first and E acts on the seal
	# in front of the lamp. Fresh-context review, round 2 (13/12): a zone to
	# x 108 still does that in the strip x 117-120, which is on the drawn lamp.
	# From x 117 rightwards the seal must not be in reach at all (probe 12.5),
	# on the walkway above included, so it can never be entered first there.
	var stolen := 0
	var first_stolen := ""
	var px := 117.0
	while px <= 140.0:
		var py := 60.0
		while py <= 140.0:
			var p := Vector2(px, py)
			var nearest := Vector2(clampf(p.x, zone.position.x, zone.end.x), clampf(p.y, zone.position.y, zone.end.y))
			if p.distance_to(nearest) <= 12.5:
				stolen += 1
				if first_stolen.is_empty():
					first_stolen = str(p)
			py += 1.0
		px += 1.0
	a.equals(stolen, 0, "no spot from x 117 rightwards reaches the seal (first: %s)" % first_stolen)
	a.is_true(zone.end.x <= OLD_ZONE.end.x, "the seal's zone ends no further right (%s) than it did (%s)" % [zone.end.x, OLD_ZONE.end.x])
	a.is_true(_reaches(LAMP_ZONE, Vector2(118, 92)) and not _reaches(zone, Vector2(118, 92)), "above the drawn lamp at (118, 92) only the lamp answers")
	# The walkway above the seal really is open (the count above is not blind),
	# and the seal's own two tiles stay solid.
	var solid := {}
	for child in room.get_children():
		if not child is TileMapLayer:
			continue
		for cell in child.get_used_cells():
			var data: TileData = child.get_cell_tile_data(cell)
			if data != null and data.get_collision_polygons_count(0) > 0:
				solid[cell] = true
	a.is_true(not solid.has(Vector2i(5, 4)) and not solid.has(Vector2i(6, 4)), "the walkway above the seal is walkable")
	a.is_true(solid.has(Vector2i(5, 5)) and solid.has(Vector2i(6, 5)), "the seal's two tiles are solid")
	room.free()
