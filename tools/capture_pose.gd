extends RefCounted

## Where the player stands for a capture beside one of the cast (studio
## review, BUG-01): level with them, SIDE px to one side, the two facing each
## other - never inside a wall or a tray, never overlapping the person. The
## player's facing is set here; the cast member turns to the player on their
## own (npc_presence.gd notices anyone within 56 px). No in-game standoff:
## this is only how the capture tools stage a shot.
##
## A cast member's anchor sits at their feet (the sprite 12 px above it, half
## of 48 texels at half scale); the player's feet are FEET px under their
## body's origin, so the two stand on one line.

const SIDE := 20.0
const FEET := 8.0
const LEVEL_SLACK := 8
## The player's sprite about their body (player.tscn: 16x24 world px, drawn
## 4 px above it), and a cast member's about their sprite's centre.
const PLAYER_RECT := Rect2(-8, -16, 16, 24)
const CAST_HALF := Vector2(8, 12)


## The cast member standing on this anchor, if any: a room sprite whose feet
## are at the anchor.
static func cast_at(room: Node, anchor: Node2D) -> Node2D:
	for child in room.get_children():
		var sprite := child as AnimatedSprite2D
		if sprite == null:
			continue
		var feet := sprite.position + Vector2(0, CAST_HALF.y)
		if feet.distance_to(anchor.position) <= 4.0:
			return sprite
	return null


## {"position", "face"} for the player beside the cast member on `anchor`,
## trying the `prefer` side (-1 left, 1 right) first - or {} if neither side
## is clear.
static func beside(player: Node2D, anchor: Node2D, cast: Node2D, prefer: int = -1) -> Dictionary:
	var room := anchor.get_parent().get_parent()
	# Level with them on either side if the body fits there, else the nearest
	# line it fits on, up to LEVEL_SLACK px off: a person standing close to a
	# tray row leaves the player's wider body a little further out.
	for step in LEVEL_SLACK * 2 + 1:
		var dy := float((step + 1) / 2) * (1.0 if step % 2 == 1 else -1.0)
		for side in [prefer, -prefer]:
			var at := anchor.global_position + Vector2(side * SIDE, -FEET + dy)
			# The whole body, not a point: a capsule half in a tray is pushed
			# out of it by the first physics step, off where it was stood.
			if blocked(room, player, at):
				continue
			if cast != null:
				var body := Rect2(at + PLAYER_RECT.position, PLAYER_RECT.size)
				var them := Rect2(cast.global_position - CAST_HALF, CAST_HALF * 2.0)
				if body.intersects(them):
					continue
			return {"position": at, "face": "E" if side < 0 else "W"}
	return {}


## Whether the player's body, stood at `at`, would overlap a solid tile of
## the room. Read from the tiles, not the physics space: a room booted this
## frame has no tile bodies in the space yet.
static func blocked(room: Node, player: Node2D, at: Vector2) -> bool:
	var half := Vector2(5, 6)
	var shape_node := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is CapsuleShape2D:
		var capsule := shape_node.shape as CapsuleShape2D
		half = Vector2(capsule.radius, capsule.height / 2.0)
	var body := Rect2(at - half, half * 2.0)
	for child in room.get_children():
		var tiles := child as TileMapLayer
		if tiles == null or tiles.tile_set == null or not tiles.collision_enabled:
			continue
		if tiles.tile_set.get_physics_layers_count() == 0:
			continue
		var from := tiles.local_to_map(body.position - tiles.position)
		var to := tiles.local_to_map(body.end - Vector2(0.01, 0.01) - tiles.position)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var data := tiles.get_cell_tile_data(Vector2i(x, y))
				if data != null and data.get_collision_polygons_count(0) > 0:
					return true
	return false
