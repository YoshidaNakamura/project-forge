extends RefCounted

const PlayerControllerScript := preload("res://scripts/player/player_controller.gd")


func run(a) -> void:
	_test_controls_enabled_flag(a)
	_test_reach(a)
	_test_glance(a)
	_test_sprite_snap(a)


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
