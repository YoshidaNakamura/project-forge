extends RefCounted

## A player who mashes ENTER files nothing by it and loses no code (fault
## sweep 11/11: the button-masher run on the web build 73, in Japanese).
##
## The report asks twice - the first ENTER arms, the second files - but the
## second had no least wait: five ENTERs in a row filed the report, which
## cannot be revised, and a double click on the filing bar did the same.
## And shift one's closing card, the one that shows the FS1 code the studio
## counts players by, went with the same mash: the first press showed its
## words whole and the second dismissed it, unread.
## The brief: a second filing press that comes straight after another press
## only starts the wait again; the card that carries a code holds for a
## moment once its words are out. Every other line moves on at the second
## press, as before (the studio's decision, kept).

const ShiftOneCode := preload("res://tests/test_shift_one_code.gd")
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const REPORTS := [
	{"id": "first", "label": "The first conclusion"},
	{"id": "second", "label": "The second conclusion"},
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_a_mash_files_no_report(a)
	_test_a_double_click_files_no_report(a)
	_test_a_held_line_stays_under_a_mash(a)
	_test_the_code_card_holds(a)
	TranslationServer.set_locale("en")


# --- the report -------------------------------------------------------------

func _report(filed: Array):
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.submit_requested.connect(func(id: String) -> void: filed.append(id))
	panel.configure(REPORTS)
	panel.open()
	panel._opened_msec = -100000
	return panel


func _test_a_mash_files_no_report(a) -> void:
	var filed: Array = []
	var panel = _report(filed)
	var bar := panel.get_node("Submit") as Label
	var consts: Dictionary = (panel.get_script() as Script).get_script_constant_map()
	a.is_true(consts.has("ARM_SETTLE_MS"), "The report names the least wait before the second press")
	a.is_true("_settle_from_msec" in panel, "and keeps when the last filing press came")
	if not consts.has("ARM_SETTLE_MS") or not "_settle_from_msec" in panel:
		_free(panel)
		return
	var settle := int(consts["ARM_SETTLE_MS"])
	a.is_true(settle >= 200 and settle <= 400, "The wait is 200 to 400 ms (%d)" % settle)
	panel._unhandled_input(_action("ui_down"))
	panel._unhandled_input(_enter())
	a.is_true(panel.armed(), "The first ENTER arms the filing")
	var window := int(panel._armed_until)
	for _i in 4:
		panel._unhandled_input(_enter())
	a.equals(filed, [], "Five ENTERs in a row file nothing")
	a.is_true(panel.armed(), "...and the filing stays armed")
	a.equals(bar.text, panel.tr(panel.ARMED_TEXT), "...with the bar still asking for ENTER again")
	a.equals(int(panel._armed_until), window, "...and its window no longer than it was")
	a.equals(int(panel.selected_index), 0, "...and the pick kept")
	# Each early press starts the wait again: a press just short of the wait
	# after the last one still files nothing.
	panel._settle_from_msec = Time.get_ticks_msec() - settle + 60
	panel._unhandled_input(_enter())
	a.equals(filed, [], "A press inside the wait files nothing")
	panel._settle_from_msec = Time.get_ticks_msec() - settle + 60
	panel._unhandled_input(_enter())
	a.equals(filed, [], "...and neither does the next one inside the wait it restarted")
	# The calm second press, after the wait: files.
	panel._settle_from_msec = Time.get_ticks_msec() - settle - 1
	panel._unhandled_input(_enter())
	a.equals(filed, ["first"], "ENTER after the wait files the pick")
	_free(panel)

	# The window still ends by itself, and a press after it only arms again.
	filed = []
	panel = _report(filed)
	panel._unhandled_input(_action("ui_down"))
	for _i in 3:
		panel._unhandled_input(_enter())
	panel._armed_until = Time.get_ticks_msec() - 1
	panel._process(0.016)
	a.equals(panel.armed(), false, "A mash does not keep the window open: it ends as before")
	panel._settle_from_msec = 0
	panel._unhandled_input(_enter())
	a.is_true(panel.armed() and filed.is_empty(), "ENTER after the window arms again and files nothing")
	_free(panel)

	# A synthetic action press (the harness, the certified run's helpers) is
	# let by, as the opening guard has always let it by.
	filed = []
	panel = _report(filed)
	panel._unhandled_input(_action("ui_down"))
	panel._unhandled_input(_action("ui_accept"))
	panel._unhandled_input(_action("ui_accept"))
	a.equals(filed, ["first"], "Two synthetic ENTER actions file at once, as before")
	_free(panel)

	# Moving the pick while armed disarms, and the next ENTER arms for the
	# new pick (as before) - the wait does not carry over as a filing.
	filed = []
	panel = _report(filed)
	panel._unhandled_input(_action("ui_down"))
	panel._unhandled_input(_enter())
	panel._unhandled_input(_action("ui_down"))
	a.equals(panel.armed(), false, "Moving the pick disarms")
	panel._unhandled_input(_enter())
	panel._unhandled_input(_enter())
	a.equals(filed, [], "ENTER twice in a row on the new pick files nothing")
	_free(panel)


func _test_a_double_click_files_no_report(a) -> void:
	var filed: Array = []
	var panel = _report(filed)
	if not "_settle_from_msec" in panel:
		_free(panel)
		return
	var settle := int((panel.get_script() as Script).get_script_constant_map().get("ARM_SETTLE_MS", 300))
	var bar := _point_where(func(p: Vector2) -> bool: return panel.file_bar_at(p))
	a.is_true(bar.x >= 0.0, "The filing bar lies under some point of the screen")
	if bar.x < 0.0:
		_free(panel)
		return
	panel._unhandled_input(_action("ui_down"))
	panel._unhandled_input(_click(bar))
	panel._unhandled_input(_click(bar))
	a.equals(filed, [], "A double click on the filing bar files nothing")
	a.is_true(panel.armed(), "...it arms, and waits")
	panel._settle_from_msec = Time.get_ticks_msec() - settle - 1
	panel._unhandled_input(_click(bar))
	a.equals(filed, ["first"], "A click after the wait files the pick")
	_free(panel)


# --- the line that carries a code --------------------------------------------

func _test_a_held_line_stays_under_a_mash(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var gone: Array = []
	panel.dismissed.connect(func() -> void: gone.append(true))
	a.is_true(panel.has_method("hold_dismissal"), "The panel answers hold_dismissal(msec)")
	a.is_true("_whole_msec" in panel, "and keeps when the line's words were all out")
	if not panel.has_method("hold_dismissal") or not "_whole_msec" in panel:
		tree.root.remove_child(panel)
		panel.free()
		return
	# A plain line, not held: the first press shows it whole, the second
	# moves on - the rule every line has, kept.
	panel.present("ILYAN", "A plain line.")
	panel._unhandled_input(_enter())
	panel._unhandled_input(_enter())
	a.is_true(not panel.visible and gone.size() == 1, "A plain line moves on at the second press, as before")

	# The held line.
	gone.clear()
	panel.present("END OF SHIFT", "The code is FS1-AAAA-BBBB.")
	panel.hold_dismissal(1500)
	for _i in 5:
		panel._unhandled_input(_enter())
	a.is_true(panel.visible, "Five ENTERs leave a held line up")
	a.is_true(not panel.is_revealing(), "...with its words whole")
	a.equals(gone, [], "...and nothing dismissed")
	for event in [_key(KEY_ESCAPE), _key(KEY_ESCAPE), _key(KEY_E), _key(KEY_SPACE), _click(Vector2(320, 300))]:
		panel._unhandled_input(event)
	a.is_true(panel.visible and gone.is_empty(), "ESC, E, SPACE and a click inside the hold leave it up too")
	# The hold is measured from the words being whole, and ends by itself.
	panel._whole_msec = Time.get_ticks_msec() - 1501
	panel._unhandled_input(_enter())
	a.is_true(not panel.visible and gone.size() == 1, "After the hold, one ENTER moves on")

	# The hold belongs to the line it was asked for: the next line has none.
	gone.clear()
	panel.present("ILYAN", "The line after.")
	panel._unhandled_input(_enter())
	panel._unhandled_input(_enter())
	a.is_true(not panel.visible and gone.size() == 1, "The next line is not held")

	# A synthetic action press is let by, as the other guards let it by.
	gone.clear()
	panel.present("END OF SHIFT", "The code is FS1-AAAA-BBBB.")
	panel.hold_dismissal(1500)
	panel._unhandled_input(_action("ui_accept"))
	panel._unhandled_input(_action("ui_accept"))
	a.is_true(not panel.visible, "Two synthetic ENTER actions move a held line on at once")
	tree.root.remove_child(panel)
	panel.free()


func _test_the_code_card_holds(a) -> void:
	var consts: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	a.is_true(consts.has("CODE_CARD_HOLD_MS"), "Main names how long the code card holds")
	var hold := int(consts.get("CODE_CARD_HOLD_MS", 0))
	a.is_true(hold >= 1000 and hold <= 2500, "The hold is 1 to 2.5 seconds (%d ms)" % hold)
	var helper = ShiftOneCode.new()
	var main = helper._boot(a, "user://saves_test_mash_guards_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	var reports: Array = main.content.get("reports", [])
	main._record_pillar(String((reports[0] as Dictionary).get("id", "")))
	main._present_chapter_end()
	var panel = main.dialogue
	a.is_true(panel.visible, "Shift one's closing card is up")
	a.is_true(RegEx.create_from_string(FS1).search(String(panel.body_label.text)) != null, "...with the FS1 code on it")
	if not "_whole_msec" in panel:
		helper._cleanup(main)
		return
	for _i in 5:
		panel._unhandled_input(_enter())
	a.is_true(panel.visible, "Five ENTERs in a row leave the code card up")
	a.is_true(RegEx.create_from_string(FS1).search(String(panel.body_label.text)) != null, "...still showing the code")
	a.is_true(not panel.is_revealing(), "...whole")
	a.equals(String(main.chapter_path), String(main.chapter_paths[0]), "...and shift two not begun by the mash")
	panel._whole_msec = Time.get_ticks_msec() - hold - 1
	panel._unhandled_input(_enter())
	a.is_true(not panel.visible or not String(panel.body_label.text).contains("FS1-"),
		"After the hold, ENTER moves on from the code card")
	helper._cleanup(main)


# --- helpers ----------------------------------------------------------------

func _enter() -> InputEventKey:
	return _key(KEY_ENTER)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _action(action_name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = true
	return event


func _click(at: Vector2) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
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
