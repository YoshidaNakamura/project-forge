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
