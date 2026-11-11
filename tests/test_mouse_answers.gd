extends RefCounted

## A player who reaches for the mouse is answered (fault sweep 11/11: a
## mouse-only tester on the web build 73).
##
## The picker, the title, the settings rows, the board's tabs and the report's
## cards all take a click, so a player who starts with the mouse goes on with
## it. Then the room took no click and said nothing - the key strip had gone
## after its 25 seconds - and the footers that say "ESC resume shift",
## "ESC close" and "ESC back" looked like the buttons around them and ignored
## the click. The brief:
##   - a left click in the room, with nothing open, shows the key strip again
##     for a while (the mouse does not walk; the strip says what does);
##   - a left click on the footer's ESC pair (keycap and its words) does what
##     ESC does there: the pause menu resumes (or goes back to the title's
##     menu), the board closes, the report goes back.
## Nothing else a click did changes.

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]
const SCREEN := Rect2(0, 0, 640, 360)
const REPORTS := [
	{"id": "command_coverup", "label": "Command covered it up."},
	{"id": "mara_sabotage", "label": "Mara sabotaged the drive."},
	{"id": "accident", "label": "It was an accident."},
]
## English, the longest Latin footers, and a script with its own font.
const LANGUAGES := ["en", "de", "fr", "ja", "vi"]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_a_click_in_the_room_brings_the_keys_back(a)
	_test_the_pause_footer_takes_a_click(a)
	_test_the_title_settings_footer_takes_a_click(a)
	_test_the_board_footer_takes_a_click(a)
	_test_the_report_footer_takes_a_click(a)
	TranslationServer.set_locale("en")


# --- the room ---------------------------------------------------------------

func _test_a_click_in_the_room_brings_the_keys_back(a) -> void:
	var main = _boot(a, "user://saves_test_mouse_answers_room_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var hud = main.hud
	# The title is up: a click there is the title's, and no strip starts.
	hud.controls_until_msec = 0
	main._unhandled_input(_click_at(Vector2(600, 20)))
	a.equals(float(hud.controls_alpha()), 0.0, "A click on the title starts no key strip")

	main._dismiss_title()
	_read_every_line(main)
	a.is_true(not main._is_modal_ui_open(), "The room is free once the briefing is read")
	hud.controls_until_msec = 0
	a.equals(float(hud.controls_alpha()), 0.0, "The strip is gone before the click")
	var actions_before := int(main.chapter.action_count)

	# What is not a left press starts nothing.
	main._unhandled_input(_motion(Vector2(320, 180)))
	a.equals(float(hud.controls_alpha()), 0.0, "The mouse moving over the room starts nothing")
	main._unhandled_input(_click_at(Vector2(320, 180), MOUSE_BUTTON_LEFT, false))
	a.equals(float(hud.controls_alpha()), 0.0, "A button coming back up starts nothing")

	main._unhandled_input(_click_at(Vector2(320, 180)))
	a.is_true(float(hud.controls_alpha()) >= 1.0, "A left click in the room shows the key strip again")
	var left := int(hud.controls_until_msec) - Time.get_ticks_msec()
	a.is_true(left >= 5000 and left <= 15000,
		"...for 5 to 15 seconds (%d ms)" % left)
	a.equals(int(main.chapter.action_count), actions_before, "The click spends nothing")
	a.is_true(not main._is_modal_ui_open(), "and opens nothing")

	# The first shift's own 25 seconds are not cut short by a click.
	hud.show_controls(25.0)
	main._unhandled_input(_click_at(Vector2(100, 300)))
	left = int(hud.controls_until_msec) - Time.get_ticks_msec()
	a.is_true(left >= 20000, "A click while the first strip holds does not shorten it (%d ms left)" % left)

	# Something open: the click is that panel's, and no strip starts behind it.
	hud.controls_until_msec = 0
	main.board_ui.show()
	main._unhandled_input(_click_at(Vector2(320, 180)))
	a.equals(float(hud.controls_alpha()), 0.0, "With the board up, a click starts no strip behind it")
	main.board_ui.hide()
	main._unhandled_input(_escape())
	a.is_true(main.pause_menu.visible, "ESC pauses")
	main._unhandled_input(_click_at(Vector2(320, 180)))
	a.equals(float(hud.controls_alpha()), 0.0, "Paused, a click starts no strip")
	main.pause_menu.close()
	main._set_paused(false)

	# Not only the first shift: a player back in shift two is answered too.
	a.is_true(main.advance_to_next_chapter(), "Shift two opens")
	_read_every_line(main)
	a.is_true(not main._is_modal_ui_open(), "Shift two's room is free once its briefing is read")
	hud.controls_until_msec = 0
	main._unhandled_input(_click_at(Vector2(320, 180)))
	a.is_true(float(hud.controls_alpha()) >= 1.0, "A left click in shift two's room shows the key strip too")
	_cleanup(main)


# --- the pause menu ---------------------------------------------------------

func _test_the_pause_footer_takes_a_click(a) -> void:
	var main = _boot(a, "user://saves_test_mouse_answers_pause_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	var menu = main.pause_menu
	a.is_true(menu.has_method("resume_at"), "The pause menu answers resume_at(point)")
	if not menu.has_method("resume_at"):
		_cleanup(main)
		return
	a.is_true(not menu.resume_at(Vector2(60, 340)), "A hidden menu has no resume pair")
	for code in LANGUAGES:
		TranslationServer.set_locale(code)
		main._unhandled_input(_escape())
		a.is_true(menu.visible and bool(main._paused), "[%s] ESC pauses" % code)
		var box := _box(func(p: Vector2) -> bool: return menu.resume_at(p), code == "en")
		a.is_true(box.size.x >= 30.0 and box.size.x <= 320.0 and box.size.y >= 6.0 and box.size.y <= 30.0,
			"[%s] The footer's ESC pair lies under a strip of the screen (%s)" % [code, box])
		a.is_true(box.position.y >= 300.0 and SCREEN.encloses(box),
			"[%s] ...in the footer, on screen (%s)" % [code, box])
		if box.size.x < 30.0:
			menu.close()
			main._set_paused(false)
			continue
		var at := box.get_center()
		a.is_true(menu.resume_at(at), "[%s] The pair's middle is the pair" % code)
		a.equals(int(menu.row_at(at)), -1, "[%s] The pair is no settings row" % code)
		a.is_true(not menu.resume_at(Vector2(box.end.x + 150.0, at.y)),
			"[%s] The footer's far side is not the pair" % code)
		# Above the footer a click is what it was: nothing.
		menu._input(_click_at(Vector2(at.x, box.position.y - 14.0)))
		a.is_true(menu.visible, "[%s] A click above the footer resumes nothing" % code)
		# Right button coming up, or the mouse moving: nothing.
		menu._input(_click_at(at, MOUSE_BUTTON_LEFT, false))
		menu._input(_motion(at))
		a.is_true(menu.visible, "[%s] Hovering the pair resumes nothing" % code)
		menu._input(_click_at(at))
		a.is_true(not menu.visible, "[%s] A left click on the ESC pair resumes, as ESC does" % code)
		a.equals(bool(main._paused), false, "[%s] ...and the world runs again" % code)
		a.is_true(not main._is_modal_ui_open(), "[%s] ...with nothing left open" % code)
	TranslationServer.set_locale("en")

	# R armed: a click only disarms, wherever it lands (the rule as it was).
	main._unhandled_input(_escape())
	var box_en := _box(func(p: Vector2) -> bool: return menu.resume_at(p), false)
	menu._unhandled_input(_key(KEY_R))
	a.is_true(menu.erase_armed(), "R arms the new game")
	menu._input(_click_at(box_en.get_center()))
	a.is_true(menu.visible and not menu.erase_armed(),
		"A click while R is armed only disarms it - the menu stays, nothing is erased")
	menu._input(_click_at(_box(func(p: Vector2) -> bool: return menu.resume_at(p), false).get_center()))
	a.is_true(not menu.visible, "The next click on the pair resumes")
	_cleanup(main)


func _test_the_title_settings_footer_takes_a_click(a) -> void:
	var main = _boot(a, "user://saves_test_mouse_answers_title_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var menu = main.pause_menu
	if not menu.has_method("resume_at"):
		a.is_true(false, "The pause menu answers resume_at(point)")
		_cleanup(main)
		return
	main._unhandled_input(_escape())
	a.is_true(menu.visible and bool(menu.from_title), "ESC at the title opens its settings")
	var box := _box(func(p: Vector2) -> bool: return menu.resume_at(p), false)
	a.is_true(box.size.x >= 20.0 and box.position.y >= 300.0,
		"The title settings' ESC back pair lies under a strip of the footer (%s)" % box)
	if box.size.x >= 20.0:
		menu._input(_click_at(box.get_center()))
		a.is_true(not menu.visible, "A left click on ESC back closes the settings")
		a.is_true(main.title_screen.visible, "...back on the title")
		a.equals(bool(main._paused), false, "...with the tree running")
		a.equals(int(main.chapter.action_count), 0, "...and no shift begun by it")
	_cleanup(main)


# --- the board --------------------------------------------------------------

func _test_the_board_footer_takes_a_click(a) -> void:
	var main = _boot(a, "user://saves_test_mouse_answers_board_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	var ui = main.board_ui
	a.is_true(ui.has_method("close_at"), "The board answers close_at(point)")
	if not ui.has_method("close_at"):
		_cleanup(main)
		return
	a.is_true(not ui.close_at(Vector2(400, 346)), "A hidden board has no close pair")
	var Glyphs = load("res://scripts/ui/input_glyphs.gd")
	var mouse_before: bool = Glyphs.mouse
	for code in LANGUAGES:
		for with_mouse in [false, true]:
			TranslationServer.set_locale(code)
			Glyphs.mouse = with_mouse
			ui.show()
			if ui.has_method("refresh_glyphs"):
				ui.refresh_glyphs()
			var tag := "[%s%s]" % [code, " mouse" if with_mouse else ""]
			var box := _box(func(p: Vector2) -> bool: return ui.close_at(p), code == "en" and not with_mouse)
			a.is_true(box.size.x >= 30.0 and box.size.x <= 260.0 and box.size.y >= 6.0 and box.size.y <= 30.0,
				"%s The hint row's ESC pair lies under a strip of the screen (%s)" % [tag, box])
			a.is_true(box.position.y >= 300.0 and SCREEN.encloses(box), "%s ...in the hint row, on screen (%s)" % [tag, box])
			if box.size.x < 30.0:
				ui.hide()
				continue
			var at := box.get_center()
			a.equals(int(ui.tab_at(at)), -1, "%s The pair is no tab" % tag)
			a.equals(int(ui.option_at(at)), -1, "%s and no entry" % tag)
			# The row's first pair (LEFT/RIGHT tab) is not the close pair.
			a.is_true(not ui.close_at(Vector2(box.position.x - 150.0, at.y)), "%s The row's other pairs are not the close pair" % tag)
			ui._unhandled_input(_click_at(Vector2(box.position.x - 150.0, at.y)))
			a.is_true(ui.visible, "%s A click elsewhere on the hint row closes nothing" % tag)
			ui._unhandled_input(_motion(at))
			a.is_true(ui.visible, "%s Hovering the pair closes nothing" % tag)
			ui._unhandled_input(_click_at(at))
			a.is_true(not ui.visible, "%s A left click on the ESC pair closes the board, as ESC does" % tag)
			a.is_true(not main._is_modal_ui_open(), "%s ...and the room is free" % tag)
	Glyphs.mouse = mouse_before
	TranslationServer.set_locale("en")
	_cleanup(main)


# --- the report -------------------------------------------------------------

func _test_the_report_footer_takes_a_click(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.configure(REPORTS)
	var filed := []
	panel.submit_requested.connect(func(id: String) -> void: filed.append(id))
	a.is_true(panel.has_method("back_at"), "The report answers back_at(point)")
	if not panel.has_method("back_at"):
		tree.root.remove_child(panel)
		panel.free()
		return
	for code in LANGUAGES:
		TranslationServer.set_locale(code)
		panel.open()
		panel._opened_msec = -100000
		var box := _box(func(p: Vector2) -> bool: return panel.back_at(p), true)
		a.is_true(box.size.x >= 20.0 and box.size.x <= 220.0 and box.size.y >= 6.0 and box.size.y <= 30.0,
			"[%s] The report's ESC back pair lies under a strip of the screen (%s)" % [code, box])
		a.is_true(SCREEN.encloses(box), "[%s] ...on screen (%s)" % [code, box])
		if box.size.x < 20.0:
			panel.hide()
			continue
		var at := box.get_center()
		a.equals(int(panel.card_at(at)), -1, "[%s] The pair is no conclusion" % code)
		a.is_true(not panel.file_bar_at(at), "[%s] and not the filing bar" % code)
		panel._unhandled_input(_motion(at))
		a.is_true(panel.visible, "[%s] Hovering the pair goes nowhere" % code)
		# A conclusion picked and armed: back still only goes back.
		panel._unhandled_input(_action("ui_down"))
		panel._unhandled_input(_action("ui_accept"))
		a.is_true(panel.armed(), "[%s] ENTER over a pick arms the filing" % code)
		panel._unhandled_input(_click_at(at))
		a.is_true(not panel.visible, "[%s] A left click on ESC back leaves the report, as ESC does" % code)
		a.equals(filed, [], "[%s] ...and files nothing" % code)
		a.is_true(not panel.back_at(at), "[%s] A hidden report has no back pair" % code)
	TranslationServer.set_locale("en")
	tree.root.remove_child(panel)
	panel.free()


# --- helpers ----------------------------------------------------------------

## The box around every point of the screen the predicate holds for. The
## whole screen on a 4 px grid when `whole`, else the lower third only.
func _box(holds: Callable, whole: bool) -> Rect2:
	var box := Rect2()
	var found := false
	var y := 0.0 if whole else 240.0
	while y < 360.0:
		var x := 0.0
		while x < 640.0:
			var p := Vector2(x + 0.5, y + 0.5)
			if holds.call(p):
				if not found:
					box = Rect2(p, Vector2.ZERO)
					found = true
				else:
					box = box.expand(p)
			x += 3.0
		y += 2.0
	return box


func _click_at(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, pressed: bool = true) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.position = at
	click.global_position = at
	return click


func _motion(at: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	return motion


func _escape() -> InputEventAction:
	return _action("ui_cancel")


func _action(action_name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = true
	return event


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _read_every_line(main) -> void:
	for _i in 16:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _cleanup(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.paused = false
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
