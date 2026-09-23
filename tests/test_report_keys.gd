extends RefCounted

## The filing screen stacks its conclusions in a column. A player who sees a
## stack presses UP and DOWN first; the panel used to answer only LEFT and
## RIGHT, and a vertical press did nothing at all.


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var panel := (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.configure([
		{"id": "first", "label": "The first conclusion"},
		{"id": "second", "label": "The second conclusion"},
	])
	panel.show()
	a.equals(panel.selected_index, 0, "The column opens on its first conclusion")
	panel._unhandled_input(_press("ui_down"))
	a.equals(panel.selected_index, 1, "DOWN should move to the next conclusion")
	panel._unhandled_input(_press("ui_up"))
	a.equals(panel.selected_index, 0, "UP should move back to the previous one")
	panel._unhandled_input(_press("ui_right"))
	a.equals(panel.selected_index, 1, "RIGHT still moves forward, for anyone used to it")
	panel.queue_free()


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
