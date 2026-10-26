extends RefCounted

## The decision takes the mouse. The board, the report and the final choice
## took keys only (QA, 21/10), and a player who clicks met a last screen that
## did nothing. Now, as on the first-launch picker: a click on a card
## considers it; a click on the card already considered is ENTER - an open
## door is committed, a locked one refuses. Hover moves nothing, the opening
## guard holds for a click as for a key, and every click is the decision's.

const PANEL := "res://scenes/ui/final_choice.tscn"
const CHOICES := [
	{"id": "obey", "label": "Obey", "detail": "Keep the record.", "consequence": "It stands."},
	{"id": "expose", "label": "Expose", "detail": "Send it on.", "consequence": "It travels."},
	{"id": "shut", "label": "Shut", "detail": "Not this run.", "locked": true},
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var panel = (load(PANEL) as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.configure({"title": "WAKE", "body": "Decide.", "locked_note": "Not yet."}, CHOICES)
	panel.open()
	panel._opened_msec = -100000   # past the opening guard
	var committed := []
	panel.choice_committed.connect(func(id: String) -> void: committed.append(id))

	a.is_true(panel.has_method("card_at"), "The decision says which card is under a point")
	if not panel.has_method("card_at"):
		_free(panel)
		return
	var points := []
	for i in CHOICES.size():
		points.append(_point_for(panel, i))
		a.is_true(points[i].x >= 0.0, "Card %d lies under some point of the screen" % (i + 1))
	if points.any(func(p: Vector2) -> bool: return p.x < 0.0):
		_free(panel)
		return
	a.equals(panel.card_at(Vector2(1, 1)), -1, "The screen's corner is no card")
	var stopping := _mouse_stoppers(panel)
	a.is_true(stopping.is_empty(),
		"No Control on the decision takes the mouse before it can (found: %s)" % ", ".join(stopping))

	panel._unhandled_input(_motion(points[1]))
	a.equals(panel.index, 0, "Hovering a card considers nothing")
	var first := _click_events(points[1])
	a.is_true(panel.take(first[0]), "A click is the decision's: nothing under it sees it")
	panel.take(first[1])
	a.equals(panel.index, 1, "A click considers that card")
	a.equals(committed.size(), 0, "and commits nothing")
	_click(panel, points[1])
	a.equals(committed, ["expose"], "A click on the card considered commits it, as ENTER does")

	panel.open()
	panel._opened_msec = -100000
	_click(panel, points[2])
	a.equals(panel.index, 2, "A click considers a locked card too")
	var refused_before: int = panel.refused_msec
	_click(panel, points[2])
	a.equals(committed.size(), 1, "A locked door refuses a click as it refuses ENTER")
	a.is_true(panel.refused_msec != refused_before, "and the refusal shows")

	panel.open()   # the opening guard starts now
	_click(panel, points[0])
	_click(panel, points[0])
	a.equals(panel.index, 0, "In the opening guard a click still considers")
	a.equals(committed.size(), 1, "but commits nothing")

	panel._opened_msec = -100000
	_click(panel, Vector2(1, 1))
	a.equals(panel.index, 0, "A click on no card moves nothing")
	a.equals(committed.size(), 1, "and commits nothing")
	_free(panel)


func _point_for(panel, card: int) -> Vector2:
	for y in range(0, 360, 3):
		for x in range(0, 640, 3):
			var p := Vector2(x, y)
			if panel.card_at(p) == card:
				return p
	return Vector2(-1, -1)


func _motion(point: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	return motion


func _click_events(point: Vector2) -> Array:
	var events := []
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = point
		click.global_position = point
		events.append(click)
	return events


func _click(panel, point: Vector2) -> void:
	for event in _click_events(point):
		panel._unhandled_input(event)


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
