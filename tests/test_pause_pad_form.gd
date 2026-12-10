extends RefCounted

## The pause menu reaches the form from a pad (T2, 10/12; written by Claude
## from Minh's brief before the fix). The cards gave the pad a way to the
## form in B108 (Y), but over the pause Y already goes to the title, so the
## pause footer hid the form pair from a pad and no button opened it.
##
## Now the pad's X opens the form over the pause, and the footer draws the
## pair as X. X is the shift log's button in play and the credits' on the
## title; over the pause (and over SETTINGS on the title) nothing else
## answers it. Nothing that had a pad button moved: Y still goes to the
## title, B, BACK and START still resume, the cards still open the form on Y.
## The pair stays hidden while R is armed, as on the keyboard, and a press
## then only disarms.
##
## What only a real machine can show: X on a real pad; on the web build,
## whether the browser counts a pad press as the player's own action (most
## do not: the footer is then expected to say "no tab opened", and O or a
## click is the way, as on the card).

const SettingsService := preload("res://scripts/app/settings_service.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const PauseCanvas := preload("res://scripts/ui/pause_canvas.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const DemoHelper := preload("res://tests/test_demo_shift1.gd")

const KEY_EN := "O open the form"
const BLOCKED_EN := "O no tab opened"

var _opened: Array = []
var _answer := true


func run(a) -> void:
	SettingsService.portal_forced = 0
	_buttons(a)
	_footer(a)
	_fits(a)
	_in_play(a)
	_from_title(a)
	InputGlyphs.pad = false
	SettingsService.portal_forced = -1
	SettingsService.demo_forced = -1
	TranslationServer.set_locale("en")


func _opener(url: String) -> bool:
	_opened.append(url)
	return _answer


## X is the pause's form button; no other button is, and the card's is still Y.
func _buttons(a) -> void:
	a.is_true(InputGlyphs.is_pause_pad_form(_pad(JOY_BUTTON_X)), "Pad X is the pause's form button")
	for button in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_BACK, JOY_BUTTON_START]:
		a.equals(InputGlyphs.is_pause_pad_form(_pad(button)), false, "...button %d is not" % button)
	var released := _pad(JOY_BUTTON_X)
	released.pressed = false
	a.equals(InputGlyphs.is_pause_pad_form(released), false, "...nor a released X")
	var key := InputEventKey.new()
	key.keycode = KEY_X
	key.pressed = true
	a.equals(InputGlyphs.is_pause_pad_form(key), false, "...nor the keyboard's X")
	InputGlyphs.pad = true
	a.equals(InputGlyphs.key("O"), "Y", "The cards still draw the form key as Y on a pad")
	InputGlyphs.pad = false


## The footer draws the pair as X on a pad, as O on a keyboard, in play and
## over the title; never while R is armed.
func _footer(a) -> void:
	for from_title in [false, true]:
		InputGlyphs.pad = true
		var pad_form := _form_pair(PauseCanvas.footer(false, from_title, KEY_EN))
		a.is_true(not pad_form.is_empty(), "Pad: the footer carries the form pair (title: %s)" % from_title)
		if not pad_form.is_empty():
			a.equals(pad_form[0], ["X"], "Pad: ...drawn as X (title: %s)" % from_title)
			a.equals(String(pad_form[1]), "open the form", "Pad: ...with its words")
		var blocked := _form_pair(PauseCanvas.footer(false, from_title, BLOCKED_EN))
		a.is_true(not blocked.is_empty() and blocked[0] == ["X"], "Pad: a refused tab is drawn as X too (title: %s)" % from_title)
		a.equals(_form_pair(PauseCanvas.footer(true, from_title, KEY_EN)), [], "Pad: no form pair while R is armed")
		var lefts: Array = PauseCanvas.footer(false, from_title, KEY_EN).filter(func(p: Array) -> bool: return String(p[2]) == "left")
		for pair in lefts:
			a.is_true(not (pair[0] as Array).has("X"), "Pad: no other pair is drawn as X (%s)" % [pair[0]])
		InputGlyphs.pad = false
		var key_form := _form_pair(PauseCanvas.footer(false, from_title, KEY_EN))
		a.is_true(not key_form.is_empty() and key_form[0] == ["O"], "Keyboard: the pair is still O (title: %s)" % from_title)


## The pad's footer fits between its margins in every language.
func _fits(a) -> void:
	var theme := load("res://assets/ui/forge_theme.tres") as Theme
	var font: Font = theme.default_font if theme != null and theme.default_font != null else ThemeDB.fallback_font
	var canvas = PauseCanvas.new()
	var probe = SettingsService.new("user://pause_pad_form_fit_%d.json" % Time.get_ticks_usec())
	InputGlyphs.pad = true
	for code in probe.available_codes():
		TranslationServer.set_locale(String(code))
		FontFallbacks.apply(String(code))
		for en in [KEY_EN, BLOCKED_EN]:
			for from_title in [false, true]:
				var x := PauseCanvas.MARGIN
				for pair in PauseCanvas.footer(false, from_title, TranslationServer.translate(en)):
					x += canvas._pair_width(font, pair[0], String(pair[1])) + 34.0
				var end := x - 34.0
				a.is_true(end <= 640.0 - PauseCanvas.MARGIN,
					"[%s] the pad footer fits (%d of %d, title: %s, %s)" % [code, end, 640.0 - PauseCanvas.MARGIN, from_title, en])
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")
	FontFallbacks.apply("en")
	canvas.free()


## In play: pause, then X opens the form with the run's codes and the pause
## stays; the shift log does not open; a refused tab says so; Y, B, BACK and
## START keep their jobs; X while R is armed only disarms.
func _in_play(a) -> void:
	var helper = DemoHelper.new()
	var main = helper._boot(a, "user://saves_test_pause_pad_form_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.form_opener = _opener
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main._unhandled_input(esc)
	var menu = main.pause_menu
	a.is_true(menu.visible, "play setup: ESC pauses")
	InputGlyphs.pad = true
	a.equals(String(menu.form_pair_text()), KEY_EN, "Pad: the pause offers the form")
	_opened.clear()
	_answer = true
	menu._unhandled_input(_pad(JOY_BUTTON_X))
	a.equals(_opened.size(), 1, "Pad: X over the pause opens the form")
	if _opened.size() == 1:
		a.equals(String(_opened[0]), main.form_url(menu.completion_code, menu.progress_code),
			"Pad: ...with the pause's codes")
	a.is_true(menu.visible, "Pad: ...and the pause stays")
	main._unhandled_input(_pad(JOY_BUTTON_X))
	a.is_true(main.shift_log == null or not main.shift_log.visible, "Pad: X over the pause opens no shift log")
	var rect: Rect2 = menu.get_node("Root/PauseCanvas").form_pair_rect()
	a.is_true(rect.has_area(), "Pad: the X pair has a place on screen (%s)" % rect)
	for button in [JOY_BUTTON_A]:
		menu._unhandled_input(_pad(button))
	a.equals(_opened.size(), 1, "Pad: A opens no form")
	a.is_true(menu._is_title_key(_pad(JOY_BUTTON_Y)), "Pad: Y still goes to the title")
	a.is_true(menu._is_pad_back(_pad(JOY_BUTTON_BACK)), "Pad: BACK still resumes")
	# A refused tab: the footer says so, still on X.
	_answer = false
	menu._unhandled_input(_pad(JOY_BUTTON_X))
	a.equals(String(menu.form_pair_text()), BLOCKED_EN, "Pad: a refused tab says so in the footer")
	_answer = true
	# R armed: the pair hides and X only disarms.
	menu._unhandled_input(_key(KEY_R))
	a.equals(menu.erase_armed(), true, "R arms the erase")
	var before := _opened.size()
	menu._unhandled_input(_pad(JOY_BUTTON_X))
	a.equals(_opened.size(), before, "Pad: X while R is armed opens no form")
	a.equals(menu.erase_armed(), false, "Pad: ...it disarms")
	a.is_true(menu.visible, "Pad: ...and the pause stays")
	# B still resumes.
	var resumed := [false]
	menu.resume_requested.connect(func() -> void: resumed[0] = true)
	menu._unhandled_input(_pad(JOY_BUTTON_B))
	a.equals(resumed[0], true, "Pad: B still resumes")
	InputGlyphs.pad = false
	if menu.visible:
		menu.close()
	main._set_paused(false)
	helper._cleanup(main)


## SETTINGS over the title: X opens the form, the credits do not open.
func _from_title(a) -> void:
	var helper = DemoHelper.new()
	var main = helper._boot(a, "user://saves_test_pause_pad_form_title_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.form_opener = _opener
	main._open_settings_from_title()
	var menu = main.pause_menu
	a.is_true(menu.visible and menu.from_title, "title setup: SETTINGS is open over the title")
	InputGlyphs.pad = true
	_opened.clear()
	_answer = true
	if String(menu.progress_code).is_empty():
		a.equals(String(menu.form_pair_text()), "", "Title, no progress code: no pair, as on the keyboard")
	else:
		menu._unhandled_input(_pad(JOY_BUTTON_X))
		a.equals(_opened.size(), 1, "Pad: X over SETTINGS opens the form")
		a.is_true(menu.visible, "Pad: ...SETTINGS stays")
	main._unhandled_input(_pad(JOY_BUTTON_X))
	a.is_true(main._credits == null or not is_instance_valid(main._credits), "Pad: X over SETTINGS opens no credits")
	InputGlyphs.pad = false
	menu.close()
	main._set_paused(false)
	helper._cleanup(main)


func _form_pair(pairs: Array) -> Array:
	for pair in pairs:
		if String(pair[2]) == "form":
			return pair
	return []


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event
