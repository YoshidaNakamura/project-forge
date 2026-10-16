extends RefCounted

## A player on a gamepad must be told to press buttons they have. The map
## from keyboard words to pad words, and the input map behind it, are held
## here: a hint that says "ENTER" to a pad, or a pad button that does
## nothing, both leave the player stuck.


func run(a) -> void:
	var was: bool = InputGlyphs.pad
	InputGlyphs.pad = false
	a.equals(InputGlyphs.key("E"), "E", "On a keyboard, E is E")
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	a.is_true(InputGlyphs.note(press), "A pad button should switch the hints to the pad")
	a.equals(InputGlyphs.key("E"), "A", "On a pad, interacting is A")
	a.equals(InputGlyphs.key("ESC"), "B", "Backing out is B")
	a.equals(InputGlyphs.key("B"), "Y", "The case board is Y")
	a.equals(InputGlyphs.keys(["W", "A", "S", "D"]), ["LS"], "WASD is the left stick")
	a.equals(
		InputGlyphs.line("ENTER  commit    ESC  back"),
		"A  commit    B  back",
		"A hint line is re-worded in one pass (ESC must not become Y)"
	)
	var drift := InputEventJoypadMotion.new()
	drift.axis = JOY_AXIS_LEFT_X
	drift.axis_value = 0.1
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	a.is_true(InputGlyphs.note(key), "A key press should switch back to the keyboard")
	a.equals(InputGlyphs.note(drift), false, "Stick drift is not a player picking up the pad")
	a.equals(InputGlyphs.key("E"), "E", "and the hints stay in keyboard words")
	InputGlyphs.pad = was

	# The pad has to be able to play the game, not just read about it.
	var needs := {
		"move_up": [JOY_BUTTON_DPAD_UP], "move_down": [JOY_BUTTON_DPAD_DOWN],
		"move_left": [JOY_BUTTON_DPAD_LEFT], "move_right": [JOY_BUTTON_DPAD_RIGHT],
		"interact": [JOY_BUTTON_A], "ui_accept": [JOY_BUTTON_A],
		"ui_cancel": [JOY_BUTTON_B, JOY_BUTTON_START], "open_board": [JOY_BUTTON_Y],
		"shift_log": [JOY_BUTTON_X],
	}
	for action in needs:
		var buttons: Array = []
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				buttons.append((event as InputEventJoypadButton).button_index)
		for wanted in needs[action]:
			a.is_true(buttons.has(wanted), "%s should answer pad button %d" % [action, wanted])
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		var stick := false
		for event in InputMap.action_get_events(action):
			stick = stick or event is InputEventJoypadMotion
		a.is_true(stick, "%s should answer the left stick" % action)

	_test_the_pause_footer_on_a_pad(a)
	_test_drift_is_not_a_player(a)


## A pad left plugged in with a drifting stick is not a player picking it up
## (R4: the founder's drifting pad flipped the keyboard run's hints to "B
## back" and "A" mid-run - any nudge past 0.5 woke the pad's words). A stick
## wakes them only held past STICK_WAKE one way for STICK_HOLD_MS; a button
## wakes them at once; a key or a click puts the keyboard's back at once; the
## triggers never wake them.
func _test_drift_is_not_a_player(a) -> void:
	var was: bool = InputGlyphs.pad
	var t := 100000
	a.is_true(InputGlyphs.STICK_WAKE >= 0.75, "A stick wakes the pad only pushed well over (%.2f)" % InputGlyphs.STICK_WAKE)
	a.is_true(InputGlyphs.STICK_HOLD_MS >= 120, "...and held there (%d ms)" % InputGlyphs.STICK_HOLD_MS)

	# Drift: nudges of 0.5 to 0.7, on both sticks, alternating sides, for two
	# seconds, the clock asked every frame between them.
	_to_keyboard(t)
	var flipped := false
	var values := [0.5, -0.55, 0.62, -0.7, 0.68, -0.6, 0.7, 0.51]
	for step in 120:
		t += 16
		var axis: int = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y][step % 4]
		flipped = InputGlyphs.note(_motion(axis, float(values[step % values.size()])), t) or flipped
		flipped = InputGlyphs.tick(t + 8) or flipped
	a.equals(flipped or InputGlyphs.pad, false, "Drift-sized nudges (0.5-0.7, alternating) never wake the pad")
	# One axis resting off-centre, as a worn stick does, for a second.
	for step in 60:
		t += 16
		flipped = InputGlyphs.note(_motion(JOY_AXIS_LEFT_X, 0.7), t) or flipped
		flipped = InputGlyphs.tick(t) or flipped
	a.equals(flipped or InputGlyphs.pad, false, "A stick resting at 0.7 never wakes the pad")
	# A resting axis reporting its zero.
	for step in 60:
		t += 16
		flipped = InputGlyphs.note(_motion(JOY_AXIS_LEFT_Y, 0.0), t) or flipped
		flipped = InputGlyphs.tick(t) or flipped
	a.equals(flipped or InputGlyphs.pad, false, "A resting axis never wakes the pad")
	# A spike past the line that falls straight back, and a jitter across it.
	InputGlyphs.note(_motion(JOY_AXIS_RIGHT_X, 0.95), t)
	InputGlyphs.note(_motion(JOY_AXIS_RIGHT_X, 0.3), t + 16)
	a.equals(InputGlyphs.tick(t + 1000) or InputGlyphs.pad, false, "A one-event spike past the line does not")
	t += 1000
	for step in 40:
		t += 16
		InputGlyphs.note(_motion(JOY_AXIS_RIGHT_Y, 0.78 if step % 2 == 0 else 0.72), t)
	a.equals(InputGlyphs.tick(t + 8) or InputGlyphs.pad, false, "Jitter across the line resets the hold each time it dips")
	# Over the line but flipping sides is a shake, not a push.
	for step in 40:
		t += 16
		InputGlyphs.note(_motion(JOY_AXIS_LEFT_X, 0.9 if step % 2 == 0 else -0.9), t)
	a.equals(InputGlyphs.tick(t + 8) or InputGlyphs.pad, false, "Full swings that flip side every event never settle into a hold")
	InputGlyphs.note(_motion(JOY_AXIS_LEFT_X, 0.0), t + 16)
	# The triggers, held all the way down for a second (some pads rest them at
	# full; the game has no trigger binding).
	for trigger in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		InputGlyphs.note(_motion(trigger, 1.0), t)
		a.equals(InputGlyphs.note(_motion(trigger, 1.0), t + 500), false, "Trigger %d held down does not wake the pad" % trigger)
		a.equals(InputGlyphs.tick(t + 1000) or InputGlyphs.pad, false, "...nor does the clock")
	t += 1000

	# A player pushing the stick: it climbs past the line and is held.
	_to_keyboard(t)
	a.equals(InputGlyphs.note(_motion(JOY_AXIS_LEFT_X, 0.4), t), false, "A push starts under the line")
	a.equals(InputGlyphs.note(_motion(JOY_AXIS_LEFT_X, 0.85), t + 16), false, "...and past it is not yet a wake")
	a.equals(InputGlyphs.note(_motion(JOY_AXIS_LEFT_X, 1.0), t + 32), false, "...nor at full, a moment in")
	a.equals(InputGlyphs.tick(t + 16 + InputGlyphs.STICK_HOLD_MS - 1), false, "...nor just short of the hold")
	a.equals(InputGlyphs.tick(t + 16 + InputGlyphs.STICK_HOLD_MS), true, "A full deflection held for the hold wakes the pad, by the clock")
	a.equals(InputGlyphs.key("ESC"), "B", "...and the hints are in pad words")
	# The same hold seen through the events alone (a stick never quite still).
	_to_keyboard(t)
	t += 16
	var woke := false
	for step in 12:
		woke = InputGlyphs.note(_motion(JOY_AXIS_LEFT_Y, -0.9 - 0.005 * (step % 3)), t + step * 16) or woke
	a.equals(woke and InputGlyphs.pad, true, "A held push wakes the pad through its own events")
	# A held stick while the player goes back to the keys: the keys win, and
	# the stick still standing there does not take them back.
	_to_keyboard(t + 400)
	a.equals(InputGlyphs.tick(t + 2000) or InputGlyphs.pad, false, "A key puts the keyboard's words back, and a stick left held does not undo it")

	# A button wakes the pad at once; a key or a click puts the keys back at once.
	_to_keyboard(t)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	a.equals(InputGlyphs.note(button, t), true, "A pad button wakes the pad at once")
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	a.equals(InputGlyphs.note(key, t + 1), true, "A key flips back to the keyboard at once")
	InputGlyphs.note(button, t + 2)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	a.equals(InputGlyphs.note(click, t + 3), true, "A click flips back too")
	InputGlyphs.note(button, t + 4)
	var glide := InputEventMouseMotion.new()
	glide.relative = Vector2(3, 1)
	a.equals(InputGlyphs.note(glide, t + 5), false, "A mouse sliding on the desk does not")
	a.equals(InputGlyphs.pad, true, "...the pad's words stay")

	# The watcher asks the clock every frame: a stick pushed and held still -
	# no more events - wakes the pad all the same.
	# On the real clock: early in a run it is under a second old, and a time
	# before zero is no time at all.
	_to_keyboard(Time.get_ticks_msec())
	var watch = load("res://scripts/ui/input_device_watch.gd").new()
	InputGlyphs.note(_motion(JOY_AXIS_LEFT_X, 1.0))
	watch._process(1.0 / 60.0)
	a.equals(InputGlyphs.pad, false, "The device watcher's frame does not wake the pad as the push begins")
	OS.delay_msec(InputGlyphs.STICK_HOLD_MS + 20)
	watch._process(1.0 / 60.0)
	a.equals(InputGlyphs.pad, true, "...and a frame after the hold wakes it for a stick held still")
	watch.free()

	_to_keyboard(Time.get_ticks_msec())
	InputGlyphs.pad = was


func _motion(axis: int, value: float) -> InputEventJoypadMotion:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis as JoyAxis
	motion.axis_value = value
	return motion


## Back to the keyboard as a player gets there: a key pressed. Any stick
## hold half-counted is forgotten with it.
func _to_keyboard(t: int) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	InputGlyphs.note(key, t)


## Every button the pause footer names on a pad is one the pause menu answers
## with that very action (R3-02: it drew "[Q] title", which no pad has, and
## "[SELECT] new game" while SELECT resumed).
func _test_the_pause_footer_on_a_pad(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var was: bool = InputGlyphs.pad
	InputGlyphs.pad = true
	var canvas_script = load("res://scripts/ui/pause_canvas.gd")
	var settings_script = load("res://scripts/app/settings_service.gd")
	var buttons := {
		"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y,
		"SELECT": JOY_BUTTON_BACK, "START": JOY_BUTTON_START,
	}
	# What each footer word must do; "keep it" only disarms a waiting R.
	var answers := {"resume shift": "resume_requested", "title": "title_requested", "keep it": ""}
	for armed in [false, true]:
		var pairs: Array = canvas_script.footer(armed, false)
		a.is_true(not pairs.is_empty(), "The pad footer names a way out (armed: %s)" % armed)
		for pair in pairs:
			var action := String(pair[1])
			a.is_true(answers.has(action), "'%s' is a footer action the menu answers" % action)
			for word in pair[0]:
				a.is_true(buttons.has(String(word)), "'%s' is a pad button" % String(word))
				if not buttons.has(String(word)) or not answers.has(action):
					continue
				var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
				tree.root.add_child(menu)
				var settings = settings_script.new("user://glyph_pause_%d_settings.json" % Time.get_ticks_usec())
				menu.configure(settings)
				menu.open()
				if armed:
					menu._erase_until = Time.get_ticks_msec() + menu.ERASE_WINDOW_MS
				var fired: Array = []
				menu.resume_requested.connect(func() -> void: fired.append("resume_requested"))
				menu.title_requested.connect(func() -> void: fired.append("title_requested"))
				menu.restart_requested.connect(func() -> void: fired.append("restart_requested"))
				var press := InputEventJoypadButton.new()
				press.button_index = buttons[String(word)]
				press.pressed = true
				press.pressure = 1.0
				menu._unhandled_input(press)
				var expected: Array = [] if String(answers[action]).is_empty() else [answers[action]]
				a.equals(fired, expected, "%s on a pad does '%s'" % [String(word), action])
				a.equals(menu.erase_armed(), false, "%s leaves no erase armed" % String(word))
				settings.clear()
				tree.root.remove_child(menu)
				menu.free()
	InputGlyphs.pad = was
