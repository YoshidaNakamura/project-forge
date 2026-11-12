extends RefCounted

## Lô 19, C-2: a double click on the board's FILE bar opened the report and
## its second click picked the middle conclusion. Spec: lo19\t1\TASK.md.

const REPORTS := [
	{"id": "first", "label": "The first conclusion"},
	{"id": "second", "label": "The second conclusion"},
	{"id": "third", "label": "The third conclusion"},
]


func run(a) -> void:
	_test_fresh_report_takes_no_pick_click(a)
	_test_double_click_never_picks_or_files(a)
	_test_single_clicks_and_keys_unchanged(a)
	_test_esc_pair_still_closes(a)


func _report(filed: Array, fresh: bool):
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.submit_requested.connect(func(id: String) -> void: filed.append(id))
	panel.configure(REPORTS)
	panel.open()
	if not fresh:
		panel._opened_msec = -100000
	return panel


func _card_point(panel, index: int) -> Vector2:
	return _point_where(func(p: Vector2) -> bool: return panel.card_at(p) == index)


func _test_fresh_report_takes_no_pick_click(a) -> void:
	var filed: Array = []
	var panel = _report(filed, true)
	var middle := _card_point(panel, 1)
	a.is_true(middle.x >= 0.0, "The middle card lies under some point")
	# Spec r2: a single click inside the opening guard still picks
	# (tests/test_mouse_report.gd pins it); only the double-click press is refused.
	panel._unhandled_input(_click(middle, true))
	a.equals(int(panel.selected_index), -1, "The second click of a double click, just after the report opens, picks nothing")
	a.is_true(not panel.armed(), "...and nothing is armed")
	a.equals(filed, [], "...and nothing filed")
	_free(panel)


func _test_double_click_never_picks_or_files(a) -> void:
	var filed: Array = []
	var panel = _report(filed, false)
	var middle := _card_point(panel, 1)
	panel._unhandled_input(_click(middle, true))
	a.equals(int(panel.selected_index), -1, "Past the guard, a double-click press picks no card")
	# A card picked by a single click: a double-click press on it is not a filing press.
	panel._unhandled_input(_click(middle, false))
	a.equals(int(panel.selected_index), 1, "A single click picks the card")
	panel._unhandled_input(_click(middle, true))
	a.is_true(not panel.armed(), "A double-click press on the picked card does not arm")
	var bar := _point_where(func(p: Vector2) -> bool: return panel.file_bar_at(p))
	a.is_true(bar.x >= 0.0, "The filing bar lies under some point")
	panel._unhandled_input(_click(bar, true))
	a.is_true(not panel.armed(), "A double-click press on the filing bar does not arm")
	a.equals(filed, [], "...and nothing filed")
	_free(panel)


func _test_single_clicks_and_keys_unchanged(a) -> void:
	var filed: Array = []
	var panel = _report(filed, true)
	# Keys move the pick at once, as before.
	panel._unhandled_input(_key(KEY_DOWN))
	a.equals(int(panel.selected_index), 0, "DOWN right after opening still picks the first card")
	_free(panel)
	filed.clear()
	panel = _report(filed, false)
	var last := _card_point(panel, 2)
	panel._unhandled_input(_click(last, false))
	a.equals(int(panel.selected_index), 2, "Past the guard a click picks a card, as before")
	panel._unhandled_input(_click(last, false))
	a.is_true(panel.armed(), "A click on the picked card arms, as before")
	panel._settle_from_msec = Time.get_ticks_msec() - 10000
	panel._unhandled_input(_click(last, false))
	a.equals(filed, ["third"], "...and a later click files it, as before")
	_free(panel)


func _test_esc_pair_still_closes(a) -> void:
	var filed: Array = []
	var panel = _report(filed, true)
	var back := _point_where(func(p: Vector2) -> bool: return panel.back_at(p))
	if back.x < 0.0:
		_free(panel)
		return
	panel._unhandled_input(_click(back, true))
	a.is_true(not panel.visible, "A double-click press on the ESC pair still closes the report")
	_free(panel)


# --- helpers ----------------------------------------------------------------

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _click(at: Vector2, double: bool) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.double_click = double
	click.position = at
	click.global_position = at
	return click


func _point_where(holds: Callable) -> Vector2:
	var y := 2.0
	while y < 360.0:
		var x := 2.0
		while x < 640.0:
			if holds.call(Vector2(x, y)):
				return Vector2(x + 2.0, y + 2.0) if holds.call(Vector2(x + 2.0, y + 2.0)) else Vector2(x, y)
			x += 4.0
		y += 3.0
	return Vector2(-1, -1)


func _free(panel) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and panel.get_parent() == tree.root:
		tree.root.remove_child(panel)
	panel.free()
