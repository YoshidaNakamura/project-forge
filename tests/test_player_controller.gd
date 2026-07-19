extends RefCounted

const PlayerControllerScript := preload("res://scripts/player/player_controller.gd")


func run(a) -> void:
	_test_controls_enabled_flag(a)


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
