extends RefCounted

## Shift one's CCTV MONITOR is in reach from the floor directly above its
## console. Written by Claude (System Asus) on 13/12/2026 before any fix, from
## Asus's own run of build 108 on itch (16:55): walking down onto the tile
## above the console, the worker is drawn behind the "CAM 04" monitor
## (frame_rect 496,216 32x24), fully hidden, and E finds nothing there, so the
## game looks frozen. The reach zone is a 24x24 box on the console
## (500,252); left, right and below it answer, above it does not.
##
## Same measure as test_seal_reach.gd and test_terminal_reach.gd: E reaches a
## target when the worker's InteractionProbe (about a circle of 12.5 px)
## overlaps the anchor's CollisionShape2D.

const ROOM := "res://scenes/cargo_room.tscn"
const TARGET := "surveillance_station"
const REACH_R := 12.0
const ANCHOR := Vector2(512, 264)
const FRAME := Rect2(496, 216, 32, 24)
const OLD_ZONE := Rect2(500, 252, 24, 24)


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
	var station: Area2D = null
	for area in anchors.get_children():
		if not area is Area2D:
			continue
		var id := String(area.get_meta("target_id", ""))
		zones[id] = _zone_of(area as Area2D)
		if id == TARGET:
			station = area as Area2D
	a.is_true(station != null, "the CCTV station is an anchor in the room")
	if station == null:
		room.free()
		return
	var shape_node := station.get_node("CollisionShape2D") as CollisionShape2D
	a.is_true(shape_node.shape is RectangleShape2D, "the station keeps a rectangle zone")
	a.equals(shape_node.scale, Vector2.ONE, "the station's zone is not scaled")
	a.equals(shape_node.rotation, 0.0, "the station's zone is not rotated")
	a.equals(station.position, ANCHOR, "the station's anchor position has not moved")
	a.equals(station.get_meta("frame_rect", null), FRAME, "the station's frame_rect is as it was")
	a.equals(String(station.get_meta("display_name", "")), "CCTV MONITOR", "the station keeps its name")
	a.equals(int(station.collision_layer), 2, "the station stays on the probe's layer")
	var zone: Rect2 = zones[TARGET]
	# The reported spots: on the open floor above the console, behind the monitor.
	var out_of_reach := 0
	var first := ""
	var y := 230.0
	while y <= 240.0:
		var x := 498.0
		while x <= 526.0:
			if not _reaches(zone, Vector2(x, y)):
				out_of_reach += 1
				if first.is_empty():
					first = str(Vector2(x, y))
			x += 2.0
		y += 2.0
	a.equals(out_of_reach, 0, "every spot on the floor above the console (x 498-526, y 230-240) is in reach (first out: %s)" % first)
	# The spots that work today keep working.
	for p in [Vector2(488, 264), Vector2(536, 264), Vector2(512, 284), Vector2(488, 254), Vector2(536, 254)]:
		a.is_true(_reaches(zone, p), "the spot at %s still reaches the station" % p)
	# Not so large that it reaches across the room.
	var bound := OLD_ZONE.merge(FRAME).grow(4.0)
	a.is_true(bound.encloses(zone), "the station's zone %s stays within the old zone and the drawn monitor (%s)" % [zone, bound])
	for other in zones:
		if other != TARGET:
			a.is_true(not zone.intersects(zones[other]), "the station's zone does not overlap %s's" % other)
			a.is_true(zone.grow(26.0).intersects(zones[other]) == false, "no other target (%s) is within two probe reaches of the station's zone" % other)
	room.free()
