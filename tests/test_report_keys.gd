extends RefCounted

## The filing screen stacks its conclusions in a column. A player who sees a
## stack presses UP and DOWN first; the panel used to answer only LEFT and
## RIGHT, and a vertical press did nothing at all.
##
## And it opens with nothing chosen (R3-01): it used to open on its first
## conclusion, which was the right answer in every shift, so ENTER-ENTER
## filed it unread. Until the player picks, ENTER does nothing.


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var panel := (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var filed: Array = []
	panel.submit_requested.connect(func(id: String) -> void: filed.append(id))
	panel.configure([
		{"id": "first", "label": "The first conclusion"},
		{"id": "second", "label": "The second conclusion"},
	])
	panel.open()
	a.equals(panel.selected_index, -1, "The column opens with nothing chosen")
	a.equals(panel._selected_id(), "", "and names no conclusion")
	a.equals((panel.get_node("Submit") as Label).text, panel.CHOOSE_TEXT, "Its bar asks for a pick")
	panel._unhandled_input(_press("ui_accept"))
	panel._unhandled_input(_press("ui_accept"))
	a.equals(panel.armed(), false, "ENTER with nothing chosen arms nothing")
	a.equals(filed, [], "and files nothing")
	panel._unhandled_input(_press("ui_down"))
	a.equals(panel.selected_index, 0, "DOWN from nothing picks the first conclusion")
	a.equals((panel.get_node("Submit") as Label).text, panel.SUBMIT_TEXT, "and the filing bar comes up")
	panel._unhandled_input(_press("ui_down"))
	a.equals(panel.selected_index, 1, "DOWN should move to the next conclusion")
	panel._unhandled_input(_press("ui_up"))
	a.equals(panel.selected_index, 0, "UP should move back to the previous one")
	panel._unhandled_input(_press("ui_right"))
	a.equals(panel.selected_index, 1, "RIGHT still moves forward, for anyone used to it")
	panel._unhandled_input(_press("ui_accept"))
	a.equals(panel.armed(), true, "ENTER over a pick arms")
	panel._unhandled_input(_press("ui_accept"))
	a.equals(filed, ["second"], "and ENTER again files the pick")
	# Opened again, nothing is chosen again, and UP from nothing lands on the
	# last card - the nearest one to a key that means "back".
	panel.hide()
	panel.open()
	a.equals(panel.selected_index, -1, "Every opening starts with nothing chosen")
	panel._unhandled_input(_press("ui_up"))
	a.equals(panel.selected_index, 1, "UP from nothing picks the last conclusion")
	panel.queue_free()


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
