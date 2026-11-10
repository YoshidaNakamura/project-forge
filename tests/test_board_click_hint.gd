extends RefCounted

## The case board's hint row names the mouse when the mouse is in use (oss
## backlog item 12, the part still open on 10/11: a click already pins - the
## commit chip, the board and the report go through MOUSE_CERT - but the row
## said "ENTER pin or unpin" to a player holding a mouse). The device is
## InputGlyphs': a mouse press makes it the mouse, a key or a pad button
## takes it back; the row then says "CLICK pin or unpin", drawn as a keycap
## like the others, in every language, and nothing else in the row changes.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const BOARD_SCENE := "res://scenes/ui/case_board.tscn"
const KEY_HINT := "LEFT/RIGHT tab · UP/DOWN evidence · ENTER pin or unpin · ESC close · ~time holds here"
const CLICK_HINT := "LEFT/RIGHT tab · UP/DOWN evidence · CLICK pin or unpin · ESC close · ~time holds here"


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var was_pad: bool = InputGlyphs.pad
	_test_the_device_follows_the_last_press(a)
	_test_click_is_a_keycap(a)
	_test_every_language_says_click_where_it_said_enter(a)
	_test_the_board_row_follows_the_device(a, tree)
	_set_mouse(false)
	InputGlyphs.pad = was_pad
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)


func _test_the_device_follows_the_last_press(a) -> void:
	a.is_true(_has_mouse(), "InputGlyphs knows whether the mouse is in use")
	_set_mouse(false)
	InputGlyphs.pad = false
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	a.is_true(InputGlyphs.note(click, 0), "A click changes the device (the interface redraws)")
	a.is_true(_mouse(), "...to the mouse")
	a.is_true(not InputGlyphs.note(click, 0), "A second click changes nothing")
	var motion := InputEventMouseMotion.new()
	InputGlyphs.note(motion, 0)
	a.is_true(_mouse(), "Moving the mouse keeps it the mouse")
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	a.is_true(InputGlyphs.note(key, 0), "A key press changes the device back")
	a.is_true(not _mouse(), "...to the keys")
	InputGlyphs.note(click, 0)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	InputGlyphs.note(button, 0)
	a.is_true(not _mouse() and InputGlyphs.pad, "A pad button after a click: the pad, not the mouse")
	# A stick held past STICK_WAKE wakes the pad too (review 10/11), by its
	# own event and by the clock.
	for by_clock in [false, true]:
		InputGlyphs.pad = false
		InputGlyphs.note(click, 0)
		var stick := InputEventJoypadMotion.new()
		stick.axis = JOY_AXIS_LEFT_X
		stick.axis_value = 1.0
		InputGlyphs.note(stick, 1000)
		if by_clock:
			InputGlyphs.tick(1000 + InputGlyphs.STICK_HOLD_MS)
		else:
			InputGlyphs.note(stick, 1000 + InputGlyphs.STICK_HOLD_MS)
		a.is_true(InputGlyphs.pad and not _mouse(),
			"A stick held after a click (%s): the pad, not the mouse" % ("clock" if by_clock else "event"))
	InputGlyphs.pad = false
	_set_mouse(false)


func _test_click_is_a_keycap(a) -> void:
	var pairs: Array = KeyHintRow.parse(CLICK_HINT)
	var found := false
	for pair in pairs:
		if (pair[0] as Array).has("CLICK") and String(pair[1]).begins_with("pin"):
			found = true
	a.is_true(found, "CLICK is drawn as a keycap before 'pin or unpin' (%s)" % [pairs])


func _test_every_language_says_click_where_it_said_enter(a) -> void:
	var codes: Array = SettingsService.new("user://click_hint_probe_%d.json" % Time.get_ticks_usec()).available_codes()
	for code in codes:
		TranslationServer.set_locale(code)
		var keys := TranslationServer.translate(KEY_HINT)
		var mouse := TranslationServer.translate(CLICK_HINT)
		if code != "en":
			a.is_true(mouse != CLICK_HINT, "[%s] The click row is translated" % code)
		a.equals(mouse, keys.replace("ENTER", "CLICK"), "[%s] ...word for word the key row with CLICK for ENTER" % code)
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)


func _test_the_board_row_follows_the_device(a, tree: SceneTree) -> void:
	var packed: PackedScene = load(BOARD_SCENE)
	var board = packed.instantiate()
	tree.root.add_child(board)
	if not board.is_node_ready():
		board._ready()
	a.is_true(board.has_method("refresh_glyphs"), "The board redraws its row when the device changes")
	a.is_true(board.is_in_group(InputGlyphs.GROUP), "...as a member of the glyph group")
	var label := board.get_node_or_null("HintLabel") as Label
	if label == null or not board.has_method("refresh_glyphs"):
		_free(tree, board)
		return
	for code in ["en", "vi", "de"]:
		TranslationServer.set_locale(code)
		_set_mouse(true)
		board.refresh_glyphs()
		a.equals(label.text, TranslationServer.translate(CLICK_HINT), "[%s] Mouse in use: the row says CLICK" % code)
		_set_mouse(false)
		board.refresh_glyphs()
		a.equals(label.text, TranslationServer.translate(KEY_HINT), "[%s] Keys in use: the row says ENTER, as before" % code)
	_free(tree, board)


func _has_mouse() -> bool:
	var script: Script = load("res://scripts/ui/input_glyphs.gd")
	return script.get("mouse") != null


func _mouse() -> bool:
	var script: Script = load("res://scripts/ui/input_glyphs.gd")
	return bool(script.get("mouse")) if _has_mouse() else false


func _set_mouse(on: bool) -> void:
	if _has_mouse():
		var script: Script = load("res://scripts/ui/input_glyphs.gd")
		script.set("mouse", on)


func _free(tree: SceneTree, node) -> void:
	if node.get_parent() == tree.root:
		tree.root.remove_child(node)
	node.free()
