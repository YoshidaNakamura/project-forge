extends RefCounted

## One press opens the feedback form with the code filled in (batch 24, P1;
## written by Claude from the brief before Cursor's change). The cards and
## the menu show a code and tell the player to note it down and type it into
## the form; O (or a click on its words in the screen's key row) now opens
## the form in a new tab with that code in its box. The URL is made in one
## place from the code on screen and nothing else; never on the portal build;
## the card or menu stays up; a known failure says so.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const CompletionCode := preload("res://scripts/app/completion_code.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const PauseCanvas := preload("res://scripts/ui/pause_canvas.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const ShiftOneHelper := preload("res://tests/test_shift_one_code.gd")
const CompletionHelper := preload("res://tests/test_completion_code.gd")

const BASE := "https://docs.google.com/forms/d/e/1FAIpQLSd4BLUuYDP4uHtF7KlEW11L3hWhlHxnAFCa5qUVxmbkSlrA_g/viewform?usp=pp_url"
const RUN := "entry.262892784"
const PROG := "entry.1607015164"
const KEY_EN := "O open the form"
const BLOCKED_EN := "O no tab opened"
const WORDS := {
	"vi": ["O mở form góp ý", "O không mở được tab"],
	"es": ["O abrir el formulario", "O no se abrió"],
	"pt_BR": ["O abrir o formulário", "O não abriu"],
	"fr": ["O formulaire", "O non ouvert"],
	"de": ["O Formular öffnen", "O nicht geöffnet"],
	"ru": ["O форма отзыва", "O не открылось"],
	"zh_CN": ["O 打开意见表", "O 未能打开"],
	"ja": ["O アンケートを開く", "O 開けませんでした"],
}
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const FRG := "FRG-[0-9A-Z]{4}-[0-9A-Z]{4}"
const FP1 := "FP1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const OLD_HINTS := [
	"Shift two is next. Note this code down, then type it into the feedback form on the game's page.",
	"Note it down, then type it into the feedback form on the game's page.",
]

var _opened: Array = []
var _answer := true


func run(a) -> void:
	SettingsService.portal_forced = 0
	_constants(a)
	_url(a)
	_translations(a)
	_fits(a)
	_shift_one_card(a)
	_sign_off(a)
	_pause_from_title(a)
	_pause_in_play(a)
	_portal(a)
	SettingsService.portal_forced = -1
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.paused = false


func _opener(url: String) -> bool:
	_opened.append(url)
	return _answer


func _constants(a) -> void:
	var m: Dictionary = (load("res://scripts/app/main.gd") as Script).get_script_constant_map()
	var p: Dictionary = (load("res://scripts/ui/pause_canvas.gd") as Script).get_script_constant_map()
	a.equals(String(m.get("FORM_URL", "")), BASE, "Main names the form's prefilled link")
	a.equals(String(m.get("FORM_RUN_ENTRY", "")), RUN, "...the completion code's box")
	a.equals(String(m.get("FORM_PROGRESS_ENTRY", "")), PROG, "...the progress code's box")
	a.equals(String(m.get("FORM_KEY", "")), KEY_EN, "Main's key row words")
	a.equals(String(m.get("FORM_BLOCKED", "")), BLOCKED_EN, "Main's failure words")
	a.equals(String(p.get("FORM_KEY", "")), KEY_EN, "The pause footer's key words are the same")
	a.equals(String(p.get("FORM_BLOCKED", "")), BLOCKED_EN, "...and its failure words")
	for path in ["res://scripts/app/main.gd", "res://scripts/ui/pause_canvas.gd"]:
		var marked := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with("const FORM_KEY :=") or line.begins_with("const FORM_BLOCKED :="):
				if line.strip_edges().ends_with("# i18n"):
					marked += 1
		a.equals(marked, 2, "%s marks both new lines # i18n" % path)


func _url(a) -> void:
	var main_script := load("res://scripts/app/main.gd")
	a.equals(main_script.form_url("FS1-AB12-CD34", ""), BASE + "&" + RUN + "=FS1-AB12-CD34", "FS1 goes in the completion box")
	a.equals(main_script.form_url("FRG-FG1K-7C70", ""), BASE + "&" + RUN + "=FRG-FG1K-7C70", "FRG goes in the completion box")
	a.equals(main_script.form_url("", "FP1-VG1V-3YZ3"), BASE + "&" + PROG + "=FP1-VG1V-3YZ3", "FP1 goes in the progress box")
	a.equals(main_script.form_url("FRG-FG1K-7C70", "FP1-VG1V-3YZ3"),
		BASE + "&" + RUN + "=FRG-FG1K-7C70&" + PROG + "=FP1-VG1V-3YZ3", "FRG and FP1 together, run code first")
	a.equals(main_script.form_url("", ""), "", "No code, no link")
	for bad in ["FRG-1234", "frg-fg1k-7c70", "FRG-FG1K-7C70&x=1", "FP1-VG1V-3YZ3", "ABC-DEFG-HIJK", " FRG-FG1K-7C70", "FRG-FG1K-7C7%"]:
		a.equals(main_script.form_url(bad, ""), "", "A run code that is not one is dropped: '%s'" % bad)
	a.equals(main_script.form_url("FS1-AB12-CD34", "FRG-FG1K-7C70"), BASE + "&" + RUN + "=FS1-AB12-CD34",
		"Only an FP1 code goes in the progress box")
	a.equals(main_script.form_url("garbage", "FP1-VG1V-3YZ3"), BASE + "&" + PROG + "=FP1-VG1V-3YZ3", "A bad run code drops alone")
	SettingsService.portal_forced = 1
	a.equals(main_script.form_url("FRG-FG1K-7C70", "FP1-VG1V-3YZ3"), "", "The portal build makes no link")
	a.equals(main_script.open_form_url(BASE + "&" + RUN + "=FRG-FG1K-7C70"), false, "...and opens none")
	SettingsService.portal_forced = 0
	a.equals(main_script.open_form_url(""), false, "An empty link opens nothing")
	var source := FileAccess.get_file_as_string("res://scripts/app/main.gd")
	a.equals(source.count("viewform?usp=pp_url"), 1, "The form's address is written once in Main")
	for path in ["res://scripts/ui/dialogue_panel.gd", "res://scripts/ui/pause_menu.gd", "res://scripts/ui/pause_canvas.gd"]:
		var other := FileAccess.get_file_as_string(path)
		a.is_true(not other.contains("docs.google") and not other.contains("shell_open") and not other.contains("window.open"),
			"%s builds and opens no link itself" % path)


func _translations(a) -> void:
	for code in WORDS:
		TranslationServer.set_locale(code)
		a.equals(TranslationServer.translate(KEY_EN), String(WORDS[code][0]), "%s: the key words are translated as given" % code)
		a.equals(TranslationServer.translate(BLOCKED_EN), String(WORDS[code][1]), "%s: the failure words are translated as given" % code)
		for w in WORDS[code]:
			a.is_true(String(w).begins_with("O "), "%s: '%s' opens with the Latin O" % [code, w])
			var pairs: Array = KeyHintRow.parse(TranslationServer.translate(String(w)))
			a.is_true(pairs.size() == 1 and (pairs[0][0] as Array) == ["O"],
				"%s: the row reads '%s' as one O pair" % [code, w])
	TranslationServer.set_locale("en")
	var pot := FileAccess.get_file_as_string("res://localization/ui.pot")
	for en in [KEY_EN, BLOCKED_EN]:
		a.equals(pot.count("msgid \"%s\"" % en), 1, "ui.pot carries '%s' once" % en)
		for code in WORDS:
			var po := FileAccess.get_file_as_string("res://localization/ui.%s.po" % code)
			a.equals(po.count("msgid \"%s\"" % en), 1, "ui.%s.po carries '%s' once" % [code, en])


## The rows hold the new pair in every language: the cards' key row inside its
## 600-px rect, the pause footer between its margins and clear of the right
## pair.
func _fits(a) -> void:
	var theme := load("res://assets/ui/forge_theme.tres") as Theme
	var font: Font = theme.default_font if theme != null and theme.default_font != null else ThemeDB.fallback_font
	var canvas = PauseCanvas.new()
	var probe = SettingsService.new("user://form_link_fit_%d.json" % Time.get_ticks_usec())
	for code in probe.available_codes():
		TranslationServer.set_locale(String(code))
		FontFallbacks.apply(String(code))
		for en in [KEY_EN, BLOCKED_EN]:
			var form := TranslationServer.translate(en)
			var rows := [
				TranslationServer.translate("ENTER continue") + " · " + form,
				TranslationServer.translate("R new game") + " · " + (TranslationServer.translate("%s~ replay") % "1/2/3") + " · " + form,
			]
			for row in rows:
				var w := KeyHintRow.line_width(font, row, 12)
				a.is_true(w <= 598.0, "[%s] the card key row fits (%d px of 600): %s" % [code, w, row])
			for from_title in [false, true]:
				var pairs: Array = PauseCanvas.footer(false, from_title, form)
				var kinds: Array = pairs.map(func(p: Array) -> String: return String(p[2]))
				a.is_true(kinds.has("form"), "[%s] the footer carries the form pair (title: %s)" % [code, from_title])
				var x := PauseCanvas.MARGIN
				var form_end := 0.0
				var right_left := 640.0 - PauseCanvas.MARGIN
				for pair in pairs:
					var pw: float = canvas._pair_width(font, pair[0], String(pair[1]))
					if String(pair[2]) == "right":
						right_left = floorf(640.0 - PauseCanvas.MARGIN - pw)
					else:
						if String(pair[2]) == "form":
							form_end = x + pw
						x += pw + 34.0
				a.is_true(form_end + 8.0 <= right_left,
					"[%s] the form pair ends clear of the right pair (%d vs %d, title: %s, %s)" % [code, form_end, right_left, from_title, form])
			a.equals(PauseCanvas.footer(true, false, form).map(func(p: Array) -> String: return String(p[2])).has("form"), false,
				"[%s] no form pair while R is armed" % code)
	InputGlyphs.pad = true
	# T2 (10/12): the pad has a form button over the pause, X (test_pause_pad_form).
	a.equals(PauseCanvas.footer(false, false, TranslationServer.translate(KEY_EN)).map(func(p: Array) -> String: return String(p[2])).has("form"), true,
		"With the pad's glyphs the form pair is drawn (as X)")
	InputGlyphs.pad = false
	a.equals(PauseCanvas.footer(false, false).size(), PauseCanvas.footer(false, false, "").size(), "The two-argument footer is today's")
	canvas.free()
	probe.clear()
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")


func _whole(panel) -> void:
	for _i in 5:
		if not panel.is_revealing() and not panel._veiling and not panel._holding:
			return
		panel._unhandled_input(_enter())


func _shift_one_card(a) -> void:
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_form_link_s1_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.form_opener = _opener
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	var reports: Array = main.content.get("reports", [])
	main._record_pillar(String((reports[0] as Dictionary).get("id", "")))
	main._present_chapter_end()
	var panel = main.dialogue
	_whole(panel)
	var body := String(panel.body_label.text)
	var found := RegEx.create_from_string(FS1).search(body)
	a.is_true(found != null, "Shift one's card shows its FS1 code")
	if found == null:
		helper._cleanup(main)
		return
	var code := found.get_string()
	a.is_true(body.contains(String(OLD_HINTS[0])), "...and still tells the player to note it down and type it")
	a.is_true(String(panel.ceremony_row_text()).ends_with(" · " + KEY_EN), "Its key row names O (got '%s')" % panel.ceremony_row_text())
	a.equals(String(panel.ceremony_keys), panel.CEREMONY_CONTINUE, "...ceremony_keys itself unchanged")
	var shift := String(main.chapter_path)
	_opened.clear()
	_answer = true
	panel._unhandled_input(_key(KEY_O))
	a.equals(_opened, [BASE + "&" + RUN + "=" + code], "O opens the form with the card's FS1 code")
	a.is_true(panel.visible and String(panel.body_label.text) == body, "...and the card stays up, unchanged")
	a.equals(String(main.chapter_path), shift, "...and shift two has not begun")
	var echo := _key(KEY_O)
	echo.echo = true
	panel._unhandled_input(echo)
	var ctrl := _key(KEY_O)
	ctrl.ctrl_pressed = true
	panel._unhandled_input(ctrl)
	a.equals(_opened.size(), 1, "A held or ctrl O opens nothing more")
	var rect: Rect2 = panel.form_pair_rect()
	a.is_true(rect.has_area() and Rect2(0, 0, 640, 360).encloses(rect), "The pair has a place on screen (%s)" % rect)
	panel._unhandled_input(_click(rect.get_center()))
	a.equals(_opened.size(), 2, "A click on the pair opens it too")
	a.is_true(panel.visible and String(panel.body_label.text) == body, "...and the card stays up")
	_answer = false
	panel._unhandled_input(_key(KEY_O))
	a.is_true(String(panel.ceremony_row_text()).ends_with(" · " + BLOCKED_EN), "A known failure says so on the row (got '%s')" % panel.ceremony_row_text())
	a.is_true(String(panel.body_label.text) == body, "...and the hand-typing line is still there")
	_answer = true
	panel._unhandled_input(_key(KEY_O))
	a.is_true(String(panel.ceremony_row_text()).ends_with(" · " + KEY_EN), "A later success puts the words back")
	main.dialogue.dismiss()
	a.equals(String(panel.form_pair), "", "Dismissed, the card drops its pair")
	_opened.clear()
	panel.show()
	panel._unhandled_input(_key(KEY_O))
	a.equals(_opened.size(), 0, "No pair, no open")
	panel.hide()
	helper._cleanup(main)


func _sign_off(a) -> void:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_form_link_end_%d" % Time.get_ticks_usec())
	if main == null:
		a.is_true(false, "Main boots")
		return
	main.form_opener = _opener
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	main.pillars = [
		{"chapter_id": "a", "hypothesis": "x", "is_canonical": true},
		{"chapter_id": "b", "hypothesis": "y", "is_canonical": true},
		{"chapter_id": "c", "hypothesis": "z", "is_canonical": true},
	]
	main._ending = {"id": "redirect", "ok": true, "title": "T", "cards": []}
	main._present_ending_close()
	var panel = main.dialogue
	panel._unhandled_input(_enter())
	panel._unhandled_input(_enter())
	_whole(panel)
	var body := String(panel.body_label.text)
	var found := RegEx.create_from_string(FRG).search(body)
	a.is_true(found != null, "The last card shows its FRG code")
	if found == null:
		helper._cleanup(main)
		return
	a.is_true(body.contains(String(OLD_HINTS[1])), "...with the note-it-down line kept")
	a.is_true(String(panel.ceremony_row_text()).contains("new game") and String(panel.ceremony_row_text()).ends_with(" · " + KEY_EN),
		"Its key row keeps its keys and names O (got '%s')" % panel.ceremony_row_text())
	_opened.clear()
	_answer = true
	panel._unhandled_input(_key(KEY_O))
	a.equals(_opened, [BASE + "&" + RUN + "=" + found.get_string()], "O opens the form with the last card's FRG code")
	a.is_true(panel.visible and main._sign_off_up, "...and the sign-off stays")
	panel._unhandled_input(_click(panel.form_pair_rect().get_center()))
	a.equals(_opened.size(), 2, "A click on the pair opens it too")
	a.is_true(panel.visible and String(panel.body_label.text) == body, "...card unchanged")
	helper._cleanup(main)


func _valid_frg() -> String:
	return CompletionCode.encode("redirect", 3, 0, "en", false, 1234)


func _pause_from_title(a) -> void:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_form_link_title_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.form_opener = _opener
	var frg := _valid_frg()
	main.progress.record_completion_code(frg)
	main._open_settings_from_title()
	var menu = main.pause_menu
	var fp1 := String(menu.progress_code)
	a.is_true(RegEx.create_from_string(FP1).search(fp1) != null, "SETTINGS shows an FP1 code (%s)" % fp1)
	a.equals(String(menu.completion_code), frg, "...and the kept FRG")
	a.equals(String(menu.form_pair_text()), KEY_EN, "Its footer names O")
	_opened.clear()
	_answer = true
	menu._unhandled_input(_key(KEY_O))
	a.equals(_opened, [BASE + "&" + RUN + "=" + frg + "&" + PROG + "=" + fp1], "O opens the form with both codes")
	a.is_true(menu.visible, "...and SETTINGS stays open")
	var rect: Rect2 = menu.get_node("Root/PauseCanvas").form_pair_rect()
	a.is_true(rect.has_area(), "The footer pair has a place (%s)" % rect)
	a.is_true(menu.form_at(rect.get_center()), "form_at finds it")
	a.is_true(not menu.resume_at(rect.get_center()), "...apart from the ESC pair")
	menu._input(_click(rect.get_center()))
	a.equals(_opened.size(), 2, "A click on it opens the form too")
	a.is_true(menu.visible, "...menu still open")
	_answer = false
	menu._unhandled_input(_key(KEY_O))
	a.equals(String(menu.form_pair_text()), BLOCKED_EN, "A known failure says so in the footer")
	menu.close()
	main._open_settings_from_title()
	a.equals(String(menu.form_pair_text()), KEY_EN, "Opened again, the footer offers the form afresh")
	InputGlyphs.pad = true
	a.equals(String(menu.form_pair_text()), KEY_EN, "With the pad's glyphs: the pair too (drawn as X)")
	InputGlyphs.pad = false
	menu.close()
	main._set_paused(false)
	helper._cleanup(main)


func _pause_in_play(a) -> void:
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_form_link_play_%d" % Time.get_ticks_usec())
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
	a.is_true(menu.visible, "ESC pauses")
	var fp1 := String(menu.progress_code)
	a.equals(String(menu.form_pair_text()), KEY_EN, "The pause footer names O")
	_opened.clear()
	_answer = true
	menu._unhandled_input(_key(KEY_O))
	a.equals(_opened, [BASE + "&" + PROG + "=" + fp1], "O opens the form with the FP1 code alone when no run has ended")
	a.is_true(menu.visible, "...and the pause stays")
	var r := _key(KEY_R)
	menu._unhandled_input(r)
	a.equals(String(menu.form_pair_text()), "", "While R is armed the pair goes")
	menu._unhandled_input(_key(KEY_O))
	a.is_true(menu.visible and _opened.size() == 1, "...and O only disarms, opening nothing")
	menu.close()
	main._set_paused(false)
	helper._cleanup(main)


func _portal(a) -> void:
	SettingsService.portal_forced = 1
	var helper = CompletionHelper.new()
	var main = helper._boot("user://saves_test_form_link_portal_%d" % Time.get_ticks_usec())
	if main == null:
		SettingsService.portal_forced = 0
		return
	main.form_opener = _opener
	_opened.clear()
	main._open_settings_from_title()
	var menu = main.pause_menu
	a.equals(String(menu.form_pair_text()), "", "Portal: no pair in SETTINGS")
	menu._unhandled_input(_key(KEY_O))
	menu.close()
	main._set_paused(false)
	main._dismiss_title()
	main._dialogue_queue.clear()
	main.dialogue.dismiss()
	main.pillars = [{"chapter_id": "a", "hypothesis": "x", "is_canonical": true}]
	main._ending = {"id": "redirect", "ok": true, "title": "T", "cards": []}
	main._present_ending_close()
	var panel = main.dialogue
	_whole(panel)
	a.equals(String(panel.form_pair), "", "Portal: no pair on the last card")
	a.is_true(not String(panel.ceremony_row_text()).contains(KEY_EN), "Portal: the row names no O")
	a.equals(panel.form_pair_rect(), Rect2(), "Portal: nothing to click")
	panel._unhandled_input(_key(KEY_O))
	main._on_card_form_requested()
	main._on_pause_form_requested()
	a.equals(_opened, [], "Portal: nothing ever opens")
	helper._cleanup(main)
	SettingsService.portal_forced = 0


func _enter() -> InputEventKey:
	return _key(KEY_ENTER)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _click(at: Vector2) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	click.global_position = at
	return click
