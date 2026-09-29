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
