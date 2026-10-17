extends RefCounted

const PlayerControllerScript := preload("res://scripts/player/player_controller.gd")


func run(a) -> void:
	_test_controls_enabled_flag(a)
	_test_reach(a)
	_test_glance(a)
	_test_sprite_snap(a)
	_test_blocked_walk(a)


## The stride follows the motion, not the keys (R3-05): pushed into a wall
## the worker stands, and sliding along one the stride slows to the share of
## speed really covered. The harness runs before the tree is live, so there
## is no physics world to step: the body is bound to a space of its own and
## moved against a real static wall with move_and_collide, and what it really
## covered goes into the stride the way _physics_process hands it
## move_and_slide's real velocity.
func _test_blocked_walk(a) -> void:
	var player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	var sprite := player.get_node("Sprite2D") as Sprite2D
	# A slab across the top of the body, already touching: 80 x 8 world px,
	# its underside at y 90, the capsule's top (radius 5, height 12) at 96 - 6.
	player.position = Vector2(100, 96)
	var space := PhysicsServer2D.space_create()
	PhysicsServer2D.space_set_active(space, true)
	PhysicsServer2D.body_set_space(player.get_rid(), space)
	var wall := PhysicsServer2D.body_create()
	PhysicsServer2D.body_set_mode(wall, PhysicsServer2D.BODY_MODE_STATIC)
	var slab := PhysicsServer2D.rectangle_shape_create()
	PhysicsServer2D.shape_set_data(slab, Vector2(40, 4))
	PhysicsServer2D.body_add_shape(wall, slab)
	PhysicsServer2D.body_set_collision_layer(wall, 1)
	PhysicsServer2D.body_set_space(wall, space)
	PhysicsServer2D.body_set_state(wall, PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, Vector2(100, 86)))
	var dt := 1.0 / 60.0

	# Held into the wall for thirty ticks: no stride frame, so no footstep.
	Input.action_press("move_up")
	var covered := 0.0
	for _tick in 30:
		covered = maxf(covered, _tick_against_the_wall(player, dt))
	Input.action_release("move_up")
	a.is_true(covered < player.speed * player.WALK_FLOOR,
		"Pushed into a wall the body covers nothing (%.1f px/s)" % covered)
	a.equals(player._anim_clock, 0.0, "...so the stride never runs")
	a.equals(player._last_stride, -1, "...no boot lands (a footstep plays only on a stride frame)")
	a.is_true(sprite.frame % player.COLUMNS < player.WALK_FIRST, "...and the sprite stands on an idle column")
	a.equals(player._facing, "N", "The keys still turn the worker to the wall")

	# Sliding along it, up and right: the stride runs at the share covered.
	# Mid-stride to start, so no boot lands outside a running tree.
	player._anim_clock = 1.0
	Input.action_press("move_up")
	Input.action_press("move_right")
	var ratio := 0.0
	var ticks := 10
	for _tick in ticks:
		ratio = maxf(ratio, _tick_against_the_wall(player, dt) / player.speed)
	Input.action_release("move_up")
	Input.action_release("move_right")
	var advanced: float = player._anim_clock - 1.0
	var full: float = player.WALK_FPS * ticks * dt
	a.is_true(ratio > player.WALK_FLOOR and ratio < 0.8,
		"Along the wall the body covers a share of its speed (%.2f)" % ratio)
	a.is_true(advanced > 0.0, "Sliding, the stride runs")
	a.is_true(advanced <= ratio * full + 0.001,
		"...no faster than the share of speed really covered (%.3f of %.3f)" % [advanced, ratio * full])
	a.is_true(advanced < full * 0.8, "...and well under the full cadence (%.3f of %.3f)" % [advanced, full])
	a.is_true(sprite.frame % player.COLUMNS >= player.WALK_FIRST, "...on a stride column")

	player.free()
	PhysicsServer2D.free_rid(wall)
	PhysicsServer2D.free_rid(slab)
	PhysicsServer2D.free_rid(space)


## One physics tick by hand: the held keys as _physics_process reads them,
## the motion against the wall (with the one slide move_and_slide would
## take), and the speed really covered into the stride. Returns that speed.
func _tick_against_the_wall(player, dt: float) -> float:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var from: Vector2 = player.global_position
	var hit: KinematicCollision2D = player.move_and_collide(direction * player.speed * dt)
	if hit != null:
		player.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	var moved: float = (player.global_position - from).length() / dt
	player._stride(dt, direction, moved)
	return moved


## Left standing, the worker glances aside after a while and looks back; a
## panel open (controls held) keeps them still.
## The body moves in floats; the sprite stands on half a world pixel.
func _test_sprite_snap(a) -> void:
	var player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.position = Vector2(100.37, 60.81)
	player._snap_sprite()
	var sprite := player.get_node("Sprite2D") as Node2D
	var at: Vector2 = (player.position + sprite.position) * 2.0
	a.is_true(at.is_equal_approx(at.round()), "The drawn figure rests on half a world pixel")
	a.is_true(absf(sprite.position.y - player.SPRITE_OFFSET.y) <= 0.25, "...within a quarter pixel of its place under the body")
	player.free()


func _test_glance(a) -> void:
	var player = PlayerControllerScript.new()
	player._facing = "S"
	player._glance(player.GLANCE_AFTER - 0.5, false)
	a.equals(player._facing, "S", "Before the wait is up the worker keeps still")
	player._glance(1.0, false)
	a.is_true(player._facing == "E" or player._facing == "W", "Then they glance aside")
	player._glance(player.GLANCE_HOLD + 0.1, false)
	a.equals(player._facing, "S", "...and look back")
	player.controls_enabled = false
	player._glance(player.GLANCE_AFTER * 2.0, false)
	a.equals(player._facing, "S", "Not while a panel holds the controls")
	player.free()


func _test_controls_enabled_flag(a) -> void:
	var player = PlayerControllerScript.new()
	# A body with its figure, as the scene has it (a bare one looked
	# $Sprite2D up and logged its absence, R4-37). Out of the tree: _ready
	# wants the scene's probe, which this flag check does not need.
	var figure := Sprite2D.new()
	figure.name = "Sprite2D"
	figure.hframes = player.COLUMNS
	figure.vframes = 4
	player.add_child(figure)
	a.is_true(
		"controls_enabled" in player,
		"PlayerController should expose controls_enabled"
	)
	if not ("controls_enabled" in player):
		player.free()
		return

	a.equals(player.controls_enabled, true, "controls_enabled should default to true")

	player.nearby_targets.clear()
	player.nearby_targets.append("seal_c17")
	var emitted: Array = []
	player.interaction_requested.connect(
		func(target_id: String) -> void:
			emitted.append(target_id)
	)

	player.controls_enabled = false
	player.velocity = Vector2(48, 0)
	player._physics_process(0.016)
	a.equals(player.velocity, Vector2.ZERO, "Disabled controls should zero velocity")

	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	player._unhandled_input(interact)
	a.equals(emitted, [], "Disabled controls should ignore interact")

	player.controls_enabled = true
	player._unhandled_input(interact)
	a.equals(emitted, ["seal_c17"], "Enabled controls should emit interact for nearby target")

	player.free()


## E at something turns the worker to it and puts their hands to it; the reach
## holds while what E opened holds the controls, ends into the idle once they
## are back, and walking off ends it at once.
func _test_reach(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	# A space of its own: the harness's world never steps, and move_and_slide
	# outside one logged body_test_motion errors into the suite (R4-37).
	var space := PhysicsServer2D.space_create()
	PhysicsServer2D.space_set_active(space, true)
	PhysicsServer2D.body_set_space(player.get_rid(), space)
	var sprite := player.get_node("Sprite2D") as Sprite2D
	a.equals(sprite.hframes, player.COLUMNS, "The sprite's columns match the controller's sheet")
	player.nearby_targets.append("seal_c17")
	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	player._unhandled_input(interact)
	a.is_true(player.is_reaching(), "E at something starts a reach")
	player.controls_enabled = false
	player._physics_process(1.0)
	a.is_true(sprite.frame % player.COLUMNS >= player.REACH_FIRST,
		"While a dialogue holds the worker, the hands stay at the work")
	player.controls_enabled = true
	player._physics_process(0.1)
	a.is_true(not player.is_reaching(), "Controls back and past the minimum, the reach ends")
	a.is_true(sprite.frame % player.COLUMNS < player.WALK_FIRST, "The reach ends into the idle")
	# A person is talked to, not handled: E at them starts no reach.
	player.people.append("mara")
	player.nearby_targets.insert(0, "mara")
	player._unhandled_input(interact)
	a.is_true(not player.is_reaching(), "E at a person turns to talk: no reach")
	player.nearby_targets.erase("mara")
	player._unhandled_input(interact)
	# Mid-stride, so the first step of the walk-off does not try to play a
	# footstep outside a running tree.
	player._anim_clock = 1.0
	Input.action_press("move_right")
	player._physics_process(0.016)
	Input.action_release("move_right")
	a.is_true(not player.is_reaching(), "Walking off ends a reach at once")
	tree.root.remove_child(player)
	player.free()
	PhysicsServer2D.free_rid(space)
