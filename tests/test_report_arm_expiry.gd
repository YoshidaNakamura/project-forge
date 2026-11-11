extends RefCounted

## The filing bar tells the truth when its window runs out (readiness review
## 11/11: two testers on the web build met it independently).
##
## The first ENTER arms the filing and the bar reads "ENTER again to SUBMIT";
## the second must come within ARM_MS. The window used to end silently: the
## bar went on saying "again", and a slower second ENTER only armed it once
## more - a careful reader who paused on CANNOT REVISE could press ENTER every
## few seconds for ever and file nothing. The brief: when the window ends the
## bar goes back to its first words by itself, with no key pressed; the
## two-press rule and its length stay as they are.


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
	panel._opened_msec = 0
	var bar := panel.get_node("Submit") as Label
	a.is_true(panel.has_method("_process"), "The panel watches its own window")
	if not panel.has_method("_process"):
		panel.queue_free()
		return
	panel._unhandled_input(_press("ui_down"))
	# Nothing armed: a frame changes nothing.
	panel._process(0.016)
	a.equals(bar.text, panel.tr(panel.SUBMIT_TEXT), "A frame with nothing armed leaves the bar alone")
	panel._unhandled_input(_press("ui_accept"))
	a.equals(panel.armed(), true, "ENTER over a pick arms")
	a.equals(bar.text, panel.tr(panel.ARMED_TEXT), "and the bar asks for ENTER again")
	# Inside the window a frame changes nothing.
	panel._process(0.016)
	a.equals(panel.armed(), true, "Inside the window the filing stays armed")
	a.equals(bar.text, panel.tr(panel.ARMED_TEXT), "and the bar still asks for ENTER again")
	# The window ends: with no key pressed, the next frame puts the bar back.
	panel._armed_until = Time.get_ticks_msec() - 1
	panel._process(0.016)
	a.equals(panel.armed(), false, "After the window nothing is armed")
	a.equals(bar.text, panel.tr(panel.SUBMIT_TEXT), "and the bar goes back to its first words by itself")
	a.equals(panel._armed_until, 0, "The spent window is cleared")
	a.equals(filed, [], "Nothing was filed by waiting")
	a.equals(panel.selected_index, 0, "The pick is kept")
	# The two-press rule is as before: ENTER arms again, ENTER inside the window files.
	panel._unhandled_input(_press("ui_accept"))
	a.equals(bar.text, panel.tr(panel.ARMED_TEXT), "ENTER after the window arms again")
	a.equals(filed, [], "and still files nothing by itself")
	panel._unhandled_input(_press("ui_accept"))
	a.equals(filed, ["first"], "ENTER again inside the window files the pick")
	# Filed: frames leave the stamped bar alone (review: the bar is marked by
	# hand, so a rewrite would show).
	panel._filed = true
	panel._armed_until = Time.get_ticks_msec() - 1
	bar.text = "STAMPED"
	panel._process(0.016)
	a.equals(bar.text, "STAMPED", "A filed report's bar is not rewritten by a frame")
	panel._filed = false
	# Hidden: a window that ends while the panel is hidden touches nothing,
	# and opening again starts clean.
	panel.hide()
	panel._armed_until = Time.get_ticks_msec() - 1
	bar.text = "UNSEEN"
	panel._process(0.016)
	a.equals(bar.text, "UNSEEN", "A hidden panel's bar is not rewritten by a frame")
	panel.open()
	panel._opened_msec = 0
	a.equals(panel.armed(), false, "Every opening starts with nothing armed")
	panel.queue_free()


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
