extends RefCounted

## The report takes the mouse. The board, the report and the final choice
## took keys only (QA, 21/10). Now, as on the first-launch picker: a click on
## a conclusion picks it; a click on the conclusion already picked is ENTER,
## and so is a click on the filing bar - the first arms the filing, the
## second files, and nothing picked or the opening guard files nothing.
## Hover moves nothing, and every click is the report's while it is up.

const PANEL := "res://scenes/ui/report_panel.tscn"
const REPORTS := [
	{"id": "command_coverup", "label": "Command covered it up."},
	{"id": "mara_sabotage", "label": "Mara sabotaged the drive."},
	{"id": "accident", "label": "It was an accident."},
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var panel = (load(PANEL) as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.configure(REPORTS)
	panel.open()
	panel._opened_msec = -100000   # past the opening guard
	var filed := []
	panel.submit_requested.connect(func(id: String) -> void: filed.append(id))

	for method in ["card_at", "file_bar_at"]:
		a.is_true(panel.has_method(method), "The report answers %s(point)" % method)
	if not panel.has_method("card_at") or not panel.has_method("file_bar_at"):
		_free(panel)
		return
	var points := []
	for i in REPORTS.size():
		points.append(_point_for(panel, i))
		a.is_true(points[i].x >= 0.0, "Conclusion %d lies under some point of the screen" % (i + 1))
	var bar := _bar_point(panel)
	a.is_true(bar.x >= 0.0, "The filing bar lies under some point of the screen")
	if bar.x < 0.0 or points.any(func(p: Vector2) -> bool: return p.x < 0.0):
		_free(panel)
		return
	a.equals(panel.card_at(bar), -1, "The filing bar is no conclusion")
	a.is_true(not panel.file_bar_at(points[0]), "and a conclusion is not the filing bar")
	var stopping := _mouse_stoppers(panel)
	a.is_true(stopping.is_empty(),
		"No Control on the report takes the mouse before it can (found: %s)" % ", ".join(stopping))

	_click(panel, bar)
	a.equals(filed.size(), 0, "With nothing picked, a click on the bar files nothing")
	a.is_true(not panel.armed(), "and arms nothing")

	panel._unhandled_input(_motion(points[1]))
	a.equals(panel.selected_index, -1, "Hovering a conclusion picks nothing")
	_click(panel, points[1])
	a.equals(panel.selected_index, 1, "A click picks that conclusion")
	a.is_true(not panel.armed() and filed.is_empty(), "and neither arms nor files")
	_click(panel, points[1])
	a.is_true(panel.armed(), "A click on the picked conclusion arms the filing, as ENTER does")
	a.equals(filed.size(), 0, "without filing yet")
	_click(panel, points[2])
	a.equals(panel.selected_index, 2, "A click on another conclusion moves the pick")
	a.is_true(not panel.armed(), "and disarms the filing")
	_click(panel, bar)
	a.is_true(panel.armed(), "A click on the bar arms the filing")
	# The second press waits ARM_SETTLE_MS after the first (fault sweep
	# 11/11: a double click filed); the wait is stood for by moving its
	# start back. test_mash_guards covers the double click itself.
	panel._settle_from_msec = Time.get_ticks_msec() - panel.ARM_SETTLE_MS - 1
	_click(panel, bar)
	a.equals(filed, ["accident"], "and a second click, after the wait, files the picked conclusion")

	panel.open()   # the opening guard starts now
	_click(panel, points[0])
	_click(panel, points[0])
	_click(panel, bar)
	a.equals(panel.selected_index, 0, "In the opening guard a click still picks")
	a.is_true(not panel.armed() and filed.size() == 1, "but neither arms nor files")
	_free(panel)


func _point_for(panel, card: int) -> Vector2:
	for y in range(0, 360, 3):
		for x in range(0, 640, 3):
			var p := Vector2(x, y)
			if panel.card_at(p) == card:
				return p
	return Vector2(-1, -1)


func _bar_point(panel) -> Vector2:
	for y in range(0, 360, 3):
		for x in range(0, 640, 3):
			var p := Vector2(x, y)
			if panel.file_bar_at(p):
				return p
	return Vector2(-1, -1)


func _motion(point: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	return motion


func _click(panel, point: Vector2) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = point
		click.global_position = point
		panel._unhandled_input(click)


## Every Control under `screen` whose mouse filter would stop a click before
## the unhandled input that answers it.
func _mouse_stoppers(screen: Node) -> Array:
	var found := []
	var stack: Array = [screen]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		var control := node as Control
		if control != null and control.mouse_filter == Control.MOUSE_FILTER_STOP:
			found.append(String(screen.get_path_to(control)))
	return found


func _free(panel) -> void:
	if panel.get_parent() != null:
		panel.get_parent().remove_child(panel)
	panel.free()
