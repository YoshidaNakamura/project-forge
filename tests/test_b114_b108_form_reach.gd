extends RefCounted

## The demo's end card must reach the form (B114, B108; written by Claude from
## the brief before the fix, 09/12). The form is where a stranger sends the
## FS1 code, and two ways to it were shut:
##
## B114 - O did nothing while the card's words were still arriving (the cover
## stepping in, the words typing), and O was read only by the key's layout
## name: a layout or a browser that names the key otherwise (a Cyrillic
## layout, an IME that reports the press as a composition) got nothing. Now
## O is read by its layout name, its physical place or its label; a press
## while the card arrives shows the card whole and opens the form at once.
##
## B108 - a player on a pad was never shown the form pair and had no button
## for it. Now the pair is shown on a pad too, drawn as Y, and pad Y opens the
## form. B still goes to the title, BACK still warns then erases, A and START
## still do nothing on the held card.
##
## What only a real machine can show: whether a real browser counts a pad
## press as the player's own action (most do not, so on the web build Y is
## expected to say "no tab opened" and the O key or a click is the way), O on
## real keyboard layouts and IMEs inside the itch frame, and Y on a real pad.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const DemoHelper := preload("res://tests/test_demo_shift1.gd")

const BASE := "https://docs.google.com/forms/d/e/1FAIpQLSd4BLUuYDP4uHtF7KlEW11L3hWhlHxnAFCa5qUVxmbkSlrA_g/viewform?usp=pp_url"
const RUN := "entry.262892784"
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const KEY_EN := "O open the form"
const BLOCKED_EN := "O no tab opened"

var _opened: Array = []
var _answer := true


func run(a) -> void:
	SettingsService.portal_forced = 0
	_glyph(a)
	_o_while_arriving(a)
	_o_by_place(a)
	_pad_reaches_the_form(a)
	_pause_o_by_place(a)
	InputGlyphs.pad = false
	SettingsService.portal_forced = -1
	SettingsService.demo_forced = -1
	TranslationServer.set_locale("en")


func _opener(url: String) -> bool:
	_opened.append(url)
	return _answer


## O is drawn as Y on a pad, and nothing that already had a pad name moved.
func _glyph(a) -> void:
	InputGlyphs.pad = true
	a.equals(InputGlyphs.key("O"), "Y", "On a pad the form key is drawn as Y")
	for row in [["E", "A"], ["ENTER", "A"], ["ESC", "B"], ["B", "Y"], ["L", "X"], ["R", "SELECT"]]:
		a.equals(InputGlyphs.key(String(row[0])), String(row[1]), "...and %s is still %s" % row)
	var pairs: Array = KeyHintRow.parse(KEY_EN)
	a.equals(InputGlyphs.keys(pairs[0][0]), ["Y"], "The form pair's key reads Y on a pad")
	a.equals(InputGlyphs.line("O open the form. Or a word with O in it."), "O open the form. Or a word with O in it.",
		"Running text is not re-worded: an O in a sentence stays an O")
	InputGlyphs.pad = false
	a.equals(InputGlyphs.key("O"), "O", "On a keyboard it is O")


## The demo card, up and still arriving: a press of O shows it whole and opens
## the form with its code, the first time.
func _o_while_arriving(a) -> void:
	var helper = DemoHelper.new()
	SettingsService.demo_forced = 1
	var main = _card(a, helper, "user://saves_test_b114_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var panel = main.dialogue
	a.is_true(panel._veiling or panel.is_revealing(), "B114 setup: the card is still arriving (veiling %s, revealing %s)"
		% [panel._veiling, panel.is_revealing()])
	a.equals(panel.ceremony_keys_shown(), false, "B114 setup: ...so its key row is hidden")
	var code := _code(panel)
	a.is_true(not code.is_empty(), "B114 setup: the card carries an FS1 code")
	_opened.clear()
	_answer = true
	panel._unhandled_input(_key(KEY_O))
	a.equals(_opened, [BASE + "&" + RUN + "=" + code], "B114: O during the cover opens the form with the card's code")
	a.is_true(panel.visible and main._demo_end_up, "B114: ...the card stays up")
	a.is_true(not panel._veiling and not panel.is_revealing(), "B114: ...and is whole now")
	a.equals(panel.ceremony_keys_shown(), true, "B114: ...with its key row showing")
	a.is_true(String(panel.ceremony_row_text()).ends_with(" · " + KEY_EN), "B114: ...naming O (got '%s')" % panel.ceremony_row_text())
	# Again, this time caught while the words type.
	main._present_demo_end()
	a.is_true(panel.is_revealing() or panel._veiling, "B114 setup: the card presented again is arriving")
	panel._unhandled_input(_key(KEY_O))
	a.equals(_opened.size(), 2, "B114: O while the words type opens the form too")
	a.is_true(not panel.is_revealing() and not panel._veiling, "B114: ...and the words are whole")
	a.is_true(panel.visible and main._demo_end_up, "B114: ...and the card stays")
	# A refused tab says so even when pressed early.
	main._present_demo_end()
	_answer = false
	panel._unhandled_input(_key(KEY_O))
	a.is_true(String(panel.ceremony_row_text()).ends_with(" · " + BLOCKED_EN), "B114: a refused tab says so (got '%s')" % panel.ceremony_row_text())
	_answer = true
	# The R key still waits for the row: a press while arriving neither warns nor erases.
	main._present_demo_end()
	main._unhandled_input(_key(KEY_R))
	a.equals(main._demo_end_warned, false, "R while the card arrives still does not warn")
	a.is_true(main._demo_end_up, "...and the card is still the demo's")
	# ENTER while arriving still only shows the card whole, and opens nothing.
	var before := _opened.size()
	panel._unhandled_input(_key(KEY_ENTER))
	a.equals(_opened.size(), before, "ENTER while arriving opens no form")
	helper._cleanup(main)
	SettingsService.demo_forced = -1


## O by where it sits or what it is labelled, on a card that is whole.
func _o_by_place(a) -> void:
	var helper = DemoHelper.new()
	SettingsService.demo_forced = 1
	var main = _card(a, helper, "user://saves_test_b114_place_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var panel = main.dialogue
	_whole(panel)
	_opened.clear()
	_answer = true
	var cyrillic := InputEventKey.new()
	cyrillic.keycode = 0x0449 as Key  # щ: what a Russian layout names the key in O's place
	cyrillic.physical_keycode = KEY_O
	cyrillic.unicode = 0x0449
	cyrillic.pressed = true
	panel._unhandled_input(cyrillic)
	a.equals(_opened.size(), 1, "B114: the key in O's place opens the form whatever the layout calls it")
	var composing := InputEventKey.new()
	composing.keycode = KEY_NONE
	composing.physical_keycode = KEY_O
	composing.pressed = true
	panel._unhandled_input(composing)
	a.equals(_opened.size(), 2, "B114: ...and when the browser names no key at all (an IME composing)")
	var labelled := InputEventKey.new()
	labelled.keycode = KEY_NONE
	labelled.physical_keycode = KEY_NONE
	labelled.key_label = KEY_O
	labelled.pressed = true
	panel._unhandled_input(labelled)
	a.equals(_opened.size(), 3, "B114: ...and when only the key's label is O")
	var by_name := InputEventKey.new()
	by_name.keycode = KEY_O
	by_name.pressed = true
	panel._unhandled_input(by_name)
	a.equals(_opened.size(), 4, "B114: ...and by its layout name alone, as before")
	for mod in ["ctrl_pressed", "alt_pressed", "meta_pressed", "echo"]:
		var held := _key(KEY_O)
		held.set(mod, true)
		panel._unhandled_input(held)
		a.equals(_opened.size(), 4, "B114: an O with %s opens nothing" % mod)
	var place_only := InputEventKey.new()
	place_only.physical_keycode = KEY_O
	place_only.pressed = true
	place_only.ctrl_pressed = true
	panel._unhandled_input(place_only)
	a.equals(_opened.size(), 4, "B114: ...nor a ctrl press in O's place")
	var dvorak := InputEventKey.new()
	dvorak.keycode = KEY_R  # Dvorak: the key in O's place is R
	dvorak.physical_keycode = KEY_O
	dvorak.key_label = KEY_R
	dvorak.pressed = true
	panel._unhandled_input(dvorak)
	a.equals(_opened.size(), 4, "B114: on Dvorak the R in O's place opens no form")
	main._unhandled_input(dvorak)
	a.equals(main._demo_end_warned, true, "B114: ...it is R, and warns as R does")
	panel._unhandled_input(_key(KEY_P))
	panel._unhandled_input(_key(KEY_0))
	a.equals(_opened.size(), 4, "B114: P and 0 open nothing")
	helper._cleanup(main)
	SettingsService.demo_forced = -1


## A player holding a pad sees the pair as Y and reaches the form with it.
func _pad_reaches_the_form(a) -> void:
	var helper = DemoHelper.new()
	SettingsService.demo_forced = 1
	InputGlyphs.pad = true
	var main = _card(a, helper, "user://saves_test_b108_%d" % Time.get_ticks_usec())
	if main == null:
		InputGlyphs.pad = false
		return
	var panel = main.dialogue
	a.equals(String(panel.form_pair), main.tr(main.FORM_KEY), "B108: on a pad the demo card still carries the form pair")
	var code := _code(panel)
	_opened.clear()
	_answer = true
	# While arriving: Y shows it whole and opens the form.
	panel._unhandled_input(_pad(JOY_BUTTON_Y))
	a.equals(_opened, [BASE + "&" + RUN + "=" + code], "B108: pad Y while the card arrives opens the form with its code")
	a.is_true(not panel.is_revealing() and not panel._veiling, "B108: ...and the card is whole")
	# Whole: Y again.
	panel._unhandled_input(_pad(JOY_BUTTON_Y))
	a.equals(_opened.size(), 2, "B108: pad Y on the whole card opens the form")
	a.is_true(panel.visible and main._demo_end_up, "B108: ...the card stays")
	var rect: Rect2 = panel.form_pair_rect()
	a.is_true(rect.has_area(), "B108: the Y pair has a place on screen (%s)" % rect)
	# Main hears Y too when the panel lets it through: no board, no log.
	main._unhandled_input(_pad(JOY_BUTTON_Y))
	a.is_true(main.board_ui == null or not main.board_ui.visible, "B108: Y on the card opens no board")
	a.is_true(main.shift_log == null or not main.shift_log.visible, "B108: ...and no shift log")
	# The other buttons keep their jobs.
	for button in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START, JOY_BUTTON_BACK]:
		panel._unhandled_input(_pad(button))
	a.equals(_opened.size(), 2, "B108: A, X, START and BACK open no form")
	var released := _pad(JOY_BUTTON_Y)
	released.pressed = false
	panel._unhandled_input(released)
	a.equals(_opened.size(), 2, "B108: a released Y opens nothing")
	panel._unhandled_input(_pad(JOY_BUTTON_B))
	a.equals(_opened.size(), 2, "B108: B opens no form")
	# A refused tab (a browser that does not count a pad press) says so.
	_answer = false
	panel._unhandled_input(_pad(JOY_BUTTON_Y))
	a.is_true(String(panel.ceremony_row_text()).ends_with(" · " + BLOCKED_EN), "B108: a refused tab says so on the row")
	_answer = true
	helper._cleanup(main)
	InputGlyphs.pad = false
	SettingsService.demo_forced = -1
	_pad_cards_outside_the_demo(a)


## The full game's shift-one card and the sign-off show the pair on a pad too.
func _pad_cards_outside_the_demo(a) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/app/main.gd")
	a.equals(source.count("not InputGlyphs.pad and dialogue != null and dialogue.has_method(\"set_form_pair\")"), 0,
		"B108: no card hides the form pair from a pad")


## The pause menu reads O the same way as the cards (B114 follow-up, 10/12):
## by name, label, or place when the layout gives no Latin letter. On Dvorak
## the R in O's place is R, and arms the erase as R does.
func _pause_o_by_place(a) -> void:
	var helper = DemoHelper.new()
	var main = helper._boot(a, "user://saves_test_b114_pause_%d" % Time.get_ticks_usec())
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
	a.is_true(menu.visible, "pause setup: ESC pauses")
	a.equals(String(menu.form_pair_text()), KEY_EN, "pause setup: the footer names O")
	_opened.clear()
	_answer = true
	var cyrillic := InputEventKey.new()
	cyrillic.keycode = 0x0449 as Key
	cyrillic.physical_keycode = KEY_O
	cyrillic.pressed = true
	menu._unhandled_input(cyrillic)
	a.equals(_opened.size(), 1, "pause: the key in O's place opens the form on a Cyrillic layout")
	var composing := InputEventKey.new()
	composing.physical_keycode = KEY_O
	composing.pressed = true
	menu._unhandled_input(composing)
	a.equals(_opened.size(), 2, "pause: ...and while an IME names no key")
	var labelled := InputEventKey.new()
	labelled.key_label = KEY_O
	labelled.pressed = true
	menu._unhandled_input(labelled)
	a.equals(_opened.size(), 3, "pause: ...and by its label alone")
	var ctrl := InputEventKey.new()
	ctrl.physical_keycode = KEY_O
	ctrl.ctrl_pressed = true
	ctrl.pressed = true
	menu._unhandled_input(ctrl)
	a.equals(_opened.size(), 3, "pause: a ctrl press in O's place opens nothing")
	a.is_true(menu.visible, "pause: ...and the pause stays")
	var dvorak := InputEventKey.new()
	dvorak.keycode = KEY_R
	dvorak.physical_keycode = KEY_O
	dvorak.key_label = KEY_R
	dvorak.pressed = true
	menu._unhandled_input(dvorak)
	a.equals(_opened.size(), 3, "pause: on Dvorak the R in O's place opens no form")
	a.equals(menu.erase_armed(), true, "pause: ...it arms the erase, as R does")
	menu.close()
	main._set_paused(false)
	helper._cleanup(main)


func _card(a, helper, root: String):
	var main = helper._boot(a, root)
	if main == null:
		return null
	main.form_opener = _opener
	main._dismiss_title()
	var reports: Array = main.content.get("reports", [])
	helper._file_shift_one(main, String((reports[0] as Dictionary).get("id", "")))
	helper._pump_to_card(main)
	a.is_true(main._demo_end_up, "setup: the demo end card is up")
	return main


func _code(panel) -> String:
	var found := RegEx.create_from_string(FS1).search(String(panel.body_label.text))
	return found.get_string() if found != null else ""


func _whole(panel) -> void:
	for _i in 5:
		if not panel.is_revealing() and not panel._veiling and not panel._holding:
			return
		panel._unhandled_input(_key(KEY_ENTER))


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
