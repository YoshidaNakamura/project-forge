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
