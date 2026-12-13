extends RefCounted

## Shift one's AUDIT TERMINAL is in reach from every side of the desk the
## player can stand against. Written by Claude (System Asus) on 12/12/2026
## before any fix, from two outside playtests of build 104 that both stopped
## before BIO-6 (itch comment 18212186: "I stood on every side of the monitor
## ... I never found the spot") and a replay on Asus the same evening: against
## the desk's left or right side E says NOTHING IN REACH - WALK CLOSER; only
## the spot below the desk's lower-left console works.
##
## Same measure as test_reach_covers_fitting.gd (shift two, Lô 21): the fitting
## is drawn at its anchor's frame_rect; E reaches a target when the worker's
## InteractionProbe (capsule r 5, h 12, scaled 2.5: about a circle of 12.5 px)
## overlaps the anchor's CollisionShape2D.

const ROOM := "res://scenes/cargo_room.tscn"
const TARGET := "cargo_terminal"
const TOUCH := Vector2(6, 7)
const REACH_R := 12.0
const ANCHOR := Vector2(496, 96)
const FRAME := Rect2(480, 64, 48, 32)
const OLD_ZONE := Rect2(484, 84, 24, 24)
## The room's other anchors, as they stand today (position, zone): unchanged.
const OTHERS := {
	"seal_c17": [Vector2(96, 112), Rect2(84, 100, 24, 24)],
	"seal_lamp": [Vector2(128, 112), Rect2(116, 100, 24, 24)],
	"mara": [Vector2(400, 216), Rect2(388, 204, 24, 24)],
	"surveillance_station": [Vector2(512, 264), Rect2(500, 252, 24, 24)],
}


func run(a) -> void:
	var room: Node = (load(ROOM) as PackedScene).instantiate()
	var anchors := room.get_node("InteractionAnchors") as Node2D
	a.equals(anchors.position, Vector2.ZERO, "InteractionAnchors stays at the origin")
	var zones := {}
	for area in anchors.get_children():
		if not area is Area2D:
			continue
		var id := String(area.get_meta("target_id", ""))
		var shape_node := area.get_node("CollisionShape2D") as CollisionShape2D
		var rect_shape := shape_node.shape as RectangleShape2D
		a.is_true(rect_shape != null, "%s keeps a rectangle zone" % id)
		if rect_shape == null:
			continue
		a.equals(shape_node.scale, Vector2.ONE, "%s's zone is not scaled" % id)
		a.equals(shape_node.rotation, 0.0, "%s's zone is not rotated" % id)
		var centre: Vector2 = (area as Area2D).position + shape_node.position
		zones[id] = Rect2(centre - rect_shape.size / 2.0, rect_shape.size)
		if OTHERS.has(id):
			a.equals((area as Area2D).position, OTHERS[id][0], "%s's anchor has not moved" % id)
			# The seal's own zone is test_seal_reach.gd's business since 13/12.
			if id != "seal_c17" and id != "surveillance_station":
				a.equals(zones[id], OTHERS[id][1], "%s's zone is as it was" % id)
		if id == TARGET:
			a.equals((area as Area2D).position, ANCHOR, "the terminal's anchor position has not moved")
			a.equals(area.get_meta("frame_rect", null), FRAME, "the terminal's frame_rect is as it was")
			a.equals(int((area as Area2D).collision_layer), 2, "the terminal stays on the probe's layer")
	a.equals(zones.size(), OTHERS.size() + 1, "the room has its five anchors")
	a.is_true(zones.has(TARGET), "the terminal is an anchor in the room")
	if zones.has(TARGET):
		var zone: Rect2 = zones[TARGET]
		var out_of_reach := 0
		var first := ""
		var area := FRAME.grow_individual(TOUCH.x, TOUCH.y, TOUCH.x, TOUCH.y)
		var y := area.position.y
		while y <= area.end.y:
			var x := area.position.x
			while x <= area.end.x:
				var p := Vector2(x, y)
				var nearest := Vector2(clampf(p.x, zone.position.x, zone.end.x), clampf(p.y, zone.position.y, zone.end.y))
				if p.distance_to(nearest) > REACH_R:
					out_of_reach += 1
					if first.is_empty():
						first = str(p)
				x += 2.0
			y += 2.0
		a.equals(out_of_reach, 0, "every spot on or against the drawn desk is in reach (first out: %s)" % first)
		# The two spots of the 12/12 replay: against the desk's left and right side.
		for p in [Vector2(474, 80), Vector2(534, 80)]:
			var near := Vector2(clampf(p.x, zone.position.x, zone.end.x), clampf(p.y, zone.position.y, zone.end.y))
			a.is_true(p.distance_to(near) <= REACH_R, "standing against the desk at %s reaches the terminal" % p)
		# The spot that works today keeps working.
		a.is_true(zone.grow(REACH_R).has_point(Vector2(496, 104)), "the spot below the console still reaches it")
		# Not so large that it reaches across the room.
		var bound := OLD_ZONE.merge(FRAME).grow(4.0)
		a.is_true(bound.encloses(zone), "the terminal's zone %s stays within the old zone and the desk (%s)" % [zone, bound])
		for other in zones:
			if other != TARGET:
				a.is_true(not zone.intersects(zones[other]), "the terminal's zone does not overlap %s's" % other)
	# Copilot CP-TR1 (12/12): the zone's top edge is the desk's top edge (y 64),
	# and an overlap has no line of sight. Nothing may be walkable north of the
	# desk within the probe's reach, or E would work through the catwalk wall.
	var solid := {}
	for child in room.get_children():
		if not child is TileMapLayer:
			continue
		for cell in child.get_used_cells():
			var data: TileData = child.get_cell_tile_data(cell)
			if data != null and data.get_collision_polygons_count(0) > 0:
				solid[cell] = true
	var open_north := 0
	for tx in range(int((FRAME.position.x - 16) / 16), int((FRAME.end.x + 16) / 16) + 1):
		for ty in range(int((FRAME.position.y - 16) / 16), int(FRAME.position.y / 16)):
			if not solid.has(Vector2i(tx, ty)):
				open_north += 1
	# The row the worker does stand on, beside the desk, is open: the count above is not blind.
	a.is_true(not solid.has(Vector2i(int((FRAME.position.x - 16) / 16), int(FRAME.position.y / 16))), "the tile left of the desk is walkable")
	a.equals(open_north, 0, "no walkable tile lies north of the desk within reach")
	room.free()
