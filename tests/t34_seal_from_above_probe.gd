extends SceneTree

## T34 (Game Lab, 14/12/2026): SEAL C-17 answers E from above, after the intro
## is skipped. Written before any T34 change, from the outside report
## (r/browser_gaming, 13/12; an AI assistant testing for another dev, not a
## real player): "I got stuck at C-17 after skipping the intro. I walked right
## up to the glowing sign from above and pressed E. Nothing happened."
##
## tests/test_seal_reach.gd measures the seal's zone on paper. This probe
## plays it: the real game boots with the intro on, ESC skips the intro, ESC
## skips the opening lines, ENTER reads the briefing away, then the worker
## WALKS on held keys (Input.parse_input_event, the door OS keyboards use, real
## physics) until it stops against the seal, and a real E press goes in. It
## passes only when that E asks for seal_c17. Every approach the player can
## walk is tried: down onto the seal's top from three spots on the walkway
## above it, in from the left side, and, as the control that worked for the
## reporter, up from below. (Right of the seal the player stands for the SEAL
## LAMP, which answers there by design: see test_seal_reach.gd.)
##
## Result on 14/12: the bug is real in the build before 13/12 and already fixed
## on main. Run at 23c240a (the seal's zone still the 24x24 box): the three
## approaches from above stop at y 73.9 with nothing in reach and E misses;
## left and below answer. Run at 1f2cc87 (after f92791d and 32d7de1): all five
## answer seal_c17.
##
## Run:  godot --headless --path . --script res://tests/t34_seal_from_above_probe.gd
## Prints "T34 PASSED" or "FAIL: ..." lines; exit code 0 / 1.
## Falsify: T34_FALSIFY=1 moves the seal's zone back to the 24x24 box it had
## before 13/12 (f92791d); the three approaches from above must then FAIL.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const AUDIO_PLAYERS := ["TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
const TARGET := "seal_c17"
## Where each walk starts and which way it walks. Tile row y 64-80 is the open
## walkway above the seal (its solid tiles are x 80-112, y 80-96).
const APPROACHES := [
	{"name": "from above, centre", "start": Vector2(96, 70), "key": KEY_S},
	{"name": "from above, left end", "start": Vector2(85, 70), "key": KEY_S},
	{"name": "from above, right end", "start": Vector2(107, 70), "key": KEY_S},
	{"name": "from the left side", "start": Vector2(66, 90), "key": KEY_D},
	{"name": "from below (control)", "start": Vector2(96, 140), "key": KEY_W},
]

var _fail: Array[String] = []
var _asked: Array[String] = []
var _missed := 0


func _initialize() -> void:
	_go()


func _go() -> void:
	SettingsService.opening_forced = 1
	var save_root := "user://saves_t34_probe_%d" % Time.get_ticks_usec()
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio: Node = main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	main.intro_cutscene = true
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	await _frames(3)

	# 1. The intro is up, as on a first run, and ESC skips it.
	_check(main.intro_up(), "the intro plays on a first run")
	await create_timer(0.8).timeout
	await _tap(KEY_ESCAPE)
	await _frames(3)
	_check(not main.intro_up(), "ESC skips the intro")
	# 2. The opening lines follow; ESC skips them too.
	_check(main.opening_up(), "the opening lines follow the skipped intro")
	await create_timer(0.8).timeout
	await _tap(KEY_ESCAPE)
	await _frames(3)
	_check(not main.opening_up(), "ESC skips the opening lines")
	# 3. ENTER reads the briefing and the time rule away, as a reader does.
	for _i in 30:
		if not main._is_modal_ui_open() and main.player.controls_enabled:
			break
		await create_timer(0.4).timeout
		await _tap(KEY_ENTER)
		await _frames(2)
	_check(not main._is_modal_ui_open(), "nothing is up over the room once the briefing is read")
	_check(main.player.controls_enabled, "the worker can walk")
	_check(main.chapter.action_count == 0, "no action is spent before the seal")

	var room: Node = main.player.get_parent()
	var seal := room.get_node_or_null("InteractionAnchors/SealC17") as Area2D
	_check(seal != null, "the room has SEAL C-17")
	if OS.get_environment("T34_FALSIFY") == "1" and seal != null:
		var shape_node := seal.get_node("CollisionShape2D") as CollisionShape2D
		var box := RectangleShape2D.new()
		box.size = Vector2(24, 24)
		shape_node.shape = box
		shape_node.position = Vector2.ZERO
		print("T34 FALSIFY: the seal's zone is back to the pre-13/12 24x24 box")
	main.player.interaction_requested.connect(func(id: String) -> void: _asked.append(id))
	main.player.interaction_missed.connect(func() -> void: _missed += 1)

	for approach in APPROACHES:
		await _walk_and_press(main, approach)

	SettingsService.opening_forced = -1
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.remove_child(main)
	main.free()
	if _fail.is_empty():
		print("T34 PASSED")
		quit(0)
	else:
		for line in _fail:
			print("FAIL: ", line)
		quit(1)


func _walk_and_press(main, approach: Dictionary) -> void:
	var player = main.player
	var name := String(approach["name"])
	# Away from every zone first, so the probe's own exit and enter signals,
	# not the probe script, decide what is in reach at the start.
	player.global_position = Vector2(600, 20)
	player.velocity = Vector2.ZERO
	await _frames(4)
	player.global_position = approach["start"]
	await _frames(4)
	_asked.clear()
	_missed = 0
	# Walk on the held key until the worker stops against the seal.
	var key: Key = approach["key"]
	var last: Vector2 = player.global_position
	var still := 0
	for _f in 240:
		_key(key, true, _f > 0)
		await physics_frame
		var now: Vector2 = player.global_position
		if now.distance_to(last) < 0.05:
			still += 1
			if still >= 8:
				break
		else:
			still = 0
		last = now
	_key(key, false, false)
	await _frames(6)
	var stood: Vector2 = player.global_position
	# The guard after controls come back (250 ms) is long over by now.
	await _tap(KEY_E)
	await _frames(2)
	var got := "nothing (a miss)" if _asked.is_empty() else ", ".join(_asked)
	print("T34 %s: started %s, stopped at %s, in reach %s, E asked for %s" % [name, approach["start"], stood, player.nearby_targets, got])
	_check(_asked == [TARGET], "%s: E at %s asks for %s (got %s)" % [name, stood, TARGET, got])
	# Put away whatever the seal opened, so the next walk starts in the room.
	for _i in 12:
		if not main._is_modal_ui_open():
			break
		await _tap(KEY_ESCAPE)
		await create_timer(0.3).timeout
	_check(not main._is_modal_ui_open(), "%s: the room is clear again" % name)
	_check(main.chapter.action_count == 0, "%s: no action was spent" % name)


func _key(physical: Key, down: bool, echo: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = physical
	event.keycode = physical
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)


func _tap(physical: Key) -> void:
	_key(physical, true, false)
	await process_frame
	await process_frame
	_key(physical, false, false)
	await process_frame


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail.append(what)
