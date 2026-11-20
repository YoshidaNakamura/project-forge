extends RefCounted

## The licence notice in the credits can be read to its end without a mouse
## (lo53; seen on the Epic exe 20/11: the down arrow pressed 12 times, the
## notice stood still). From the spec in lo53/t1/TASK.md, not from the code.

const CreditsPanel := preload("res://scripts/ui/credits_panel.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "SceneTree required")
	if tree == null:
		return
	TranslationServer.set_locale("en")
	_keys_scroll(a, tree)
	_wheel_scrolls(a, tree)
	_leaving_is_as_before(a, tree)


func _open(tree: SceneTree):
	var credits = CreditsPanel.new()
	tree.root.add_child(credits)
	if not credits.is_node_ready():
		credits._ready()
	return credits


func _bar(credits) -> VScrollBar:
	var notice := credits.find_child("LicenseNotice", true, false) as RichTextLabel
	notice.get_content_height()  # lays the lines out when no frame has run
	return notice.get_v_scroll_bar()


func _action(name: String, echo := false) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = true
	return e


func _watch(credits) -> Array:
	var closed: Array = []
	credits.closed.connect(func() -> void: closed.append(true))
	return closed


func _keys_scroll(a, tree: SceneTree) -> void:
	var credits = _open(tree)
	var closed := _watch(credits)
	var bar := _bar(credits)
	var reach := bar.max_value - bar.page
	# No frame runs in this harness, so the lines are not laid out and the bar
	# keeps its default range; the real length was seen on the exe (20/11).
	a.is_true(reach >= 100.0, "the bar has room to move (reach %.0f px)" % reach)
	a.equals(bar.value, 0.0, "the notice opens at its top")
	credits._unhandled_input(_action("ui_down"))
	var one := bar.value
	a.is_true(one >= 12.0 and one <= 140.0, "one press of down moves by a line to a page (moved %.0f px)" % one)
	credits._unhandled_input(_action("ui_down"))
	a.is_true(bar.value > one, "a second press moves further")
	credits._unhandled_input(_action("ui_up"))
	a.is_true(absf(bar.value - one) < 0.5, "up undoes one down (at %.0f, was %.0f)" % [bar.value, one])
	credits._unhandled_input(_action("ui_up"))
	credits._unhandled_input(_action("ui_up"))
	a.equals(bar.value, 0.0, "up stops at the top")
	for _i in 400:
		credits._unhandled_input(_action("ui_down"))
	a.is_true(absf(bar.value - reach) < 0.5, "down reaches the end and stops there (at %.0f of %.0f)" % [bar.value, reach])
	a.equals(closed.size(), 0, "scrolling by keys never closes the credits")
	a.is_true(is_instance_valid(credits) and not credits.is_queued_for_deletion(), "and the panel stays")
	credits.free()


func _wheel(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = Vector2(320, 230)
	return e


func _wheel_scrolls(a, tree: SceneTree) -> void:
	var credits = _open(tree)
	var closed := _watch(credits)
	var bar := _bar(credits)
	var let_go := _wheel(MOUSE_BUTTON_WHEEL_DOWN)
	let_go.pressed = false
	credits._unhandled_input(let_go)
	var key_up := _action("ui_down")
	key_up.pressed = false
	credits._unhandled_input(key_up)
	a.equals(bar.value, 0.0, "a release moves nothing")
	credits._unhandled_input(_wheel(MOUSE_BUTTON_WHEEL_DOWN))
	a.is_true(bar.value >= 12.0 and bar.value <= 140.0, "the wheel down moves by a line to a page (at %.0f px)" % bar.value)
	credits._unhandled_input(_wheel(MOUSE_BUTTON_RIGHT))
	credits._unhandled_input(_wheel(MOUSE_BUTTON_WHEEL_LEFT))
	credits._unhandled_input(_wheel(MOUSE_BUTTON_WHEEL_UP))
	a.equals(bar.value, 0.0, "the wheel up brings it back")
	a.equals(closed.size(), 0, "the wheel never closes the credits")
	credits.free()


func _leaving_is_as_before(a, tree: SceneTree) -> void:
	for name in ["ui_cancel", "ui_accept"]:
		var credits = _open(tree)
		var closed := _watch(credits)
		credits._unhandled_input(_action(name))
		a.equals(closed.size(), 1, "%s still closes the credits" % name)
		if is_instance_valid(credits) and not credits.is_queued_for_deletion():
			credits.free()
	var by_click = _open(tree)
	var closed_click := _watch(by_click)
	by_click._unhandled_input(_wheel(MOUSE_BUTTON_LEFT))
	a.equals(closed_click.size(), 1, "a left click still closes the credits")
	var by_c = _open(tree)
	var closed_c := _watch(by_c)
	var key := InputEventKey.new()
	key.keycode = KEY_C
	key.pressed = true
	by_c._unhandled_input(key)
	a.equals(closed_c.size(), 1, "C still closes the credits")
