extends RefCounted

## Lô 21 (hidden, lead 3, written before any fix): in shift two's room, a
## worker standing on or right against the DOSING STATION or the BOUNDARY
## AISLE has it in reach. The fitting is drawn at its anchor's frame_rect;
## E reaches a target when the worker's InteractionProbe (a capsule r 5,
## h 12, scaled 2.5: about a circle of 12.5 px) overlaps the anchor's
## CollisionShape2D. On c0c666a the zones sit right of / below the drawn
## fittings: standing in the middle of the drawn boundary aisle (280, 136)
## or above the dosing station's left half (40, 154) says NOTHING IN REACH
## (reach map, lo21\reach-truoc.txt).

const ROOM := "res://scenes/growth_ring.tscn"
const TARGETS := ["dosing_manifold", "boundary_aisle"]
## The worker's body half-size (capsule r 5, h 12) plus a pixel: how far
## from a fitting's edge the worker's centre is when touching it.
const TOUCH := Vector2(6, 7)
const REACH_R := 12.0
## The other anchors, as they stand today (position, zone): unchanged.
const OTHERS := {
	"rask": [Vector2(488, 232), Rect2(476, 220, 24, 24)],
	"index_terminal": [Vector2(536, 312), Rect2(524, 300, 24, 24)],
	"sample_bay": [Vector2(536, 56), Rect2(524, 44, 24, 24)],
}
const OLD_POSITION := {"dosing_manifold": Vector2(72, 176), "boundary_aisle": Vector2(312, 168)}
const FRAMES := {"dosing_manifold": Rect2(32, 160, 32, 32), "boundary_aisle": Rect2(256, 128, 48, 16)}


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
			a.equals(zones[id], OTHERS[id][1], "%s's zone is as it was" % id)
		if OLD_POSITION.has(id):
			a.equals((area as Area2D).position, OLD_POSITION[id], "%s's anchor position has not moved" % id)
			a.equals(area.get_meta("frame_rect", null), FRAMES[id], "%s's frame_rect is as it was" % id)
	for id in TARGETS:
		a.is_true(zones.has(id), "%s is an anchor in the room" % id)
		if not zones.has(id):
			continue
		var zone: Rect2 = zones[id]
		var frame: Rect2 = FRAMES[id]
		var out_of_reach := 0
		var first := ""
		var area := frame.grow_individual(TOUCH.x, TOUCH.y, TOUCH.x, TOUCH.y)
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
		a.equals(out_of_reach, 0, "%s: every spot on or against the drawn fitting is in reach (first out: %s)" % [id, first])
		# Not so large that it reaches across the room: within 24 px of the old zone or the frame.
		var old_zone := Rect2(OLD_POSITION[id] - Vector2(12, 12), Vector2(24, 24))
		var bound := old_zone.merge(frame).grow(4.0)
		a.is_true(bound.encloses(zone), "%s's zone %s stays within the old zone and the fitting (%s)" % [id, zone, bound])
		for other in zones:
			if other != id:
				a.is_true(not zone.intersects(zones[other]), "%s's zone does not overlap %s's" % [id, other])
	room.free()
