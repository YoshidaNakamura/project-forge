extends RefCounted

## On the web the first click the language screen gets is the one that gives
## the game the keyboard: it changes nothing (first-minute look at build 84,
## 18/11: one click in the middle of the window and the screen was in French).
##
## The brief: with on_web true, the first left press does nothing to the list,
## on a row or off it. Motion, a release and other buttons do not spend it. A
## key or pad press taken first means the game has the keyboard, and the first
## click then works as clicks do. After it, a click selects and a click on the
## selected row confirms, as before. Off the web nothing changes.

const LanguagePicker := preload("res://scripts/ui/language_picker.gd")
const OFFERED := [
	{"code": "en", "name": "English"},
	{"code": "vi", "name": "Tiếng Việt"},
	{"code": "fr", "name": "Français"},
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_the_first_web_click_changes_nothing(a)
	_test_the_first_web_click_off_a_row_is_the_one(a)
	_test_only_a_left_press_spends_it(a)
	_test_a_key_first_means_the_click_is_meant(a)
	_test_a_pad_press_first_means_the_click_is_meant(a)
	_test_calls_do_not_spend_it(a)
	_test_off_the_web_nothing_changes(a)
	TranslationServer.set_locale("en")


func _test_the_first_web_click_changes_nothing(a) -> void:
	var got := [""]
	var picker = _picker(true, got)
	var fr := _row_centre(picker, 2)
	picker._unhandled_input(_press(fr))
	a.equals(picker.current_code(), "en", "Web: the first click on FRANÇAIS leaves the choice on English")
	a.equals(TranslationServer.get_locale(), "en", "...and the screen in English")
	a.equals(got[0], "", "...and chooses nothing")
	picker._unhandled_input(_press(fr, false))
	picker._unhandled_input(_press(fr))
	a.equals(picker.current_code(), "fr", "Web: the second click selects the row")
	a.equals(TranslationServer.get_locale(), "fr", "...and shows it in its own words, as before")
	a.equals(got[0], "", "...without choosing it")
	picker._unhandled_input(_press(fr))
	a.equals(got[0], "fr", "Web: a click on the selected row chooses it")
	_done(picker)


func _test_the_first_web_click_off_a_row_is_the_one(a) -> void:
	var got := [""]
	var picker = _picker(true, got)
	picker._unhandled_input(_press(Vector2(8, 8)))
	a.equals(picker.current_code(), "en", "Web: a first click outside the list changes nothing")
	picker._unhandled_input(_press(_row_centre(picker, 1)))
	a.equals(picker.current_code(), "vi", "...and the next click, on a row, selects it")
	_done(picker)

	# The first click on the row already selected does not confirm it either.
	picker = _picker(true, got)
	picker._unhandled_input(_press(_row_centre(picker, 0)))
	a.equals(got[0], "", "Web: a first click on the selected row chooses nothing")
	picker._unhandled_input(_press(_row_centre(picker, 0)))
	a.equals(got[0], "en", "...the next one does")
	_done(picker)


func _test_only_a_left_press_spends_it(a) -> void:
	var got := [""]
	var picker = _picker(true, got)
	var fr := _row_centre(picker, 2)
	var motion := InputEventMouseMotion.new()
	motion.position = fr
	picker._unhandled_input(motion)
	picker._unhandled_input(_press(fr, false))
	picker._unhandled_input(_press(fr, true, MOUSE_BUTTON_RIGHT))
	picker._unhandled_input(_press(fr, true, MOUSE_BUTTON_WHEEL_DOWN))
	a.equals(picker.current_code(), "en", "Web: motion, a release, a right click and the wheel select nothing")
	picker._unhandled_input(_press(fr))
	a.equals(picker.current_code(), "en", "...and do not spend the first click: the left press after them changes nothing")
	a.equals(TranslationServer.get_locale(), "en", "...the screen stays in English")
	picker._unhandled_input(_press(fr))
	a.equals(picker.current_code(), "fr", "...and the one after that selects")
	_done(picker)


func _test_a_key_first_means_the_click_is_meant(a) -> void:
	var got := [""]
	var picker = _picker(true, got)
	picker._unhandled_input(_action("ui_down"))
	a.equals(picker.current_code(), "vi", "Web: DOWN moves the choice")
	picker._unhandled_input(_press(_row_centre(picker, 2)))
	a.equals(picker.current_code(), "fr", "Web: after a key, the first click selects at once")
	_done(picker)

	# Any key the picker swallows shows the game has the keyboard.
	picker = _picker(true, got)
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.physical_keycode = KEY_W
	key.pressed = true
	picker._unhandled_input(key)
	a.equals(picker.current_code(), "en", "Web: a key that is not the picker's moves nothing")
	picker._unhandled_input(_press(_row_centre(picker, 1)))
	a.equals(picker.current_code(), "vi", "...but the first click after it selects at once")
	_done(picker)


func _test_a_pad_press_first_means_the_click_is_meant(a) -> void:
	var got := [""]
	var picker = _picker(true, got)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	pad.pressed = true
	picker._unhandled_input(pad)
	picker._unhandled_input(_press(_row_centre(picker, 2)))
	a.equals(picker.current_code(), "fr", "Web: after a pad press, the first click selects at once")
	_done(picker)


	# A key or a pad button coming back up is not a press (review, lo45).
	picker = _picker(true, got)
	var key_up := InputEventKey.new()
	key_up.keycode = KEY_DOWN
	key_up.physical_keycode = KEY_DOWN
	key_up.pressed = false
	picker._unhandled_input(key_up)
	var pad_up := InputEventJoypadButton.new()
	pad_up.button_index = JOY_BUTTON_Y
	pad_up.pressed = false
	picker._unhandled_input(pad_up)
	picker._unhandled_input(_press(_row_centre(picker, 2)))
	a.equals(picker.current_code(), "en", "Web: a key and a pad button coming up do not make the first click a meant one")
	_done(picker)


func _test_calls_do_not_spend_it(a) -> void:
	var got := [""]
	var picker = _picker(true, got)
	picker.move(1)
	picker.select(0)
	picker.configure(OFFERED, "en")
	picker._unhandled_input(_press(_row_centre(picker, 2)))
	a.equals(picker.current_code(), "en", "Web: move(), select() and configure() called directly do not spend the first click")
	_done(picker)


func _test_off_the_web_nothing_changes(a) -> void:
	var got := [""]
	var picker = _picker(false, got)
	var fr := _row_centre(picker, 2)
	picker._unhandled_input(_press(fr))
	a.equals(picker.current_code(), "fr", "Off the web the first click selects, as before")
	a.equals(TranslationServer.get_locale(), "fr", "...and previews")
	a.equals(got[0], "", "...without choosing")
	picker._unhandled_input(_press(fr))
	a.equals(got[0], "fr", "Off the web the second click on it chooses")
	_done(picker)


# --- helpers ----------------------------------------------------------------

func _picker(web: bool, got: Array):
	TranslationServer.set_locale("en")
	got[0] = ""
	var tree := Engine.get_main_loop() as SceneTree
	var picker = LanguagePicker.new()
	picker.on_web = web
	tree.root.add_child(picker)
	picker.configure(OFFERED, "en")
	picker.chosen.connect(func(code: String) -> void: got[0] = code)
	return picker


func _done(picker) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.remove_child(picker)
	picker.free()
	TranslationServer.set_locale("en")


func _row_centre(picker, index: int) -> Vector2:
	return (picker._row_rect(picker.panel_rect(), index) as Rect2).get_center()


func _press(at: Vector2, pressed: bool = true, button: int = MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.position = at
	return click


func _action(name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	return event
