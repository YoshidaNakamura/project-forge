extends RefCounted

## Batch 81 (written by Claude, Game Lab, from the spec before Cursor's run;
## System HP 01/12 10:3x, finding B126).
## In the demo the same FS1 code is called SHIFT ONE CODE on the end card and
## COMPLETION CODE in the pause menu and in SETTINGS, while the feedback form
## asks for "the shift-one code (FS1-XXXX-XXXX)" and keeps "Completion code"
## for the full game's FRG code. The question this answers: does a player who
## finished shift one recognise which code to put in the form?
##
## Spec:
## - the pause canvas names an FS1 code with the very msgid the end card uses,
##   main.SHIFT_ONE_CODE_LINE ("SHIFT ONE CODE: %s"); an FRG code keeps
##   COMPLETION_CODE_LINE. No new string: every language already has both.
## - pause_menu.completion_line() (and the canvas's) answers the line as drawn,
##   "" when no code is drawn.
## - the line still fits: in SETTINGS and paused, nine languages, every text
##   size, it stays in the band, clear of the title's words and of the
##   progress code and its hint, at a readable height.
## - the note under the codes is unchanged.

const RoundTrip := preload("res://tests/test_save_round_trip.gd")
const Demo := preload("res://tests/test_demo_shift1.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const LOCALES := ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const BAND := Rect2(36, 20, 568, 42)
const SHIFT_LINE := "SHIFT ONE CODE: %s"
const DONE_LINE := "COMPLETION CODE: %s"
const NEW_HINT := "Note it down, then type it into the feedback form on the game's page."
const FS1_WIDE := "FS1-WWWW-WWWW"
const FRG_WIDE := "FRG-WWWW-WWWW"


func run(a) -> void:
	InputGlyphs.pad = false
	_one_msgid(a)
	_layout(a)
	_the_demo(a)
	TranslationServer.set_locale("en")
	InputGlyphs.pad = false


func _line(menu) -> String:
	if menu == null or not menu.has_method("completion_line"):
		return "<no completion_line()>"
	return String(menu.completion_line())


func _as_wide_as(menu, rect: Rect2, line: String) -> bool:
	var canvas = menu.get_node_or_null("Root/PauseCanvas")
	if canvas == null or line.is_empty():
		return false
	var font: Font = canvas._ui_font()
	for size in range(6, 33):
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if absf(w - rect.size.x) <= 1.0:
			return true
	return false


func _one_msgid(a) -> void:
	var main_script: Script = load("res://scripts/app/main.gd")
	var consts: Dictionary = main_script.get_script_constant_map()
	a.equals(String(consts.get("SHIFT_ONE_CODE_LINE", "")), SHIFT_LINE, "the end card's line is SHIFT ONE CODE: %s")
	for loc in LOCALES:
		TranslationServer.set_locale(loc)
		var shift := String(TranslationServer.translate(SHIFT_LINE))
		var done := String(TranslationServer.translate(DONE_LINE))
		a.is_true(shift.contains("%s") and done.contains("%s"), "%s: both lines keep their %%s" % loc)
		a.is_true(shift != done, "%s: the two names differ (%s / %s)" % [loc, shift, done])
		if loc != "en":
			a.is_true(shift != SHIFT_LINE, "%s: SHIFT ONE CODE is translated" % loc)
	TranslationServer.set_locale("en")


func _layout(a) -> void:
	var rt = RoundTrip.new()
	var main = rt._boot(a, "user://saves_test_lo81_layout_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var menu = main.pause_menu
	a.is_true(menu.has_method("completion_line"), "the pause menu answers completion_line()")
	main._open_settings_from_title()
	menu.completion_code = ""
	a.equals(_line(menu), "", "no code: no line")
	menu.close()
	main._set_paused(false)
	var title: Label = menu.get_node("Root/Title")
	for title_mode in [true, false]:
		menu.open(title_mode)
		menu.progress_code = "FP1-WWWW-WWWW"
		for loc in LOCALES:
			TranslationServer.set_locale(loc)
			# The full game's code keeps its name.
			menu.completion_code = FRG_WIDE
			if menu.has_method("_reword"):
				menu._reword()
			menu._refresh()
			a.equals(_line(menu), String(TranslationServer.translate(DONE_LINE)) % FRG_WIDE,
				"%s, %s: an FRG code is still the completion code" % ["SETTINGS" if title_mode else "paused", loc])
			menu.completion_code = FS1_WIDE
			for step in SettingsService.TEXT_SCALES:
				main.settings.set_text_scale(float(step))
				if menu.has_method("_reword"):
					menu._reword()
				menu._refresh()
				var at := "%s, %s, text %d%%" % ["SETTINGS" if title_mode else "paused", loc, roundi(float(step) * 100.0)]
				a.equals(_line(menu), String(TranslationServer.translate(SHIFT_LINE)) % FS1_WIDE,
					"%s: an FS1 code is named as on the end card" % at)
				a.equals(_line(menu), String(main.tr(main.SHIFT_ONE_CODE_LINE)) % FS1_WIDE,
					"%s: ...the very line main draws on the card" % at)
				var rects: Array = menu.progress_rects()
				var extra: Array = menu.completion_rects()
				a.equals([rects.size(), extra.size()], [2, 1], "%s: progress code, hint and the FS1 line drawn" % at)
				if rects.size() != 2 or extra.size() != 1:
					continue
				a.equals(String(menu.progress_hint()), TranslationServer.translate(NEW_HINT), "%s: the note is unchanged" % at)
				var font := title.get_theme_font("font")
				var w := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
				var origin := title.position + (title.get_parent() as Control).position
				var words := Rect2(origin.x + (title.size.x - w) * 0.5, origin.y, w, title.size.y)
				# The words drawn are the words answered: the rectangle is as
				# wide as the answered line at some whole size, and the old
				# name at that size is not that wide.
				a.is_true(_as_wide_as(menu, extra[0], _line(menu)),
					"%s: %s is as wide as '%s' at a whole size" % [at, str(extra[0]), _line(menu)])
				var all: Array = [rects[0], rects[1], extra[0]]
				for r in all:
					a.is_true(BAND.encloses(r), "%s: %s inside %s" % [at, str(r), str(BAND)])
					a.is_true(not (r as Rect2).intersects(words), "%s: %s clears the title's words %s" % [at, str(r), str(words)])
					a.is_true((r as Rect2).size.y >= 8.0, "%s: %s is a readable line" % [at, str(r)])
				for i in all.size():
					for j in range(i + 1, all.size()):
						a.is_true(not (all[i] as Rect2).intersects(all[j]), "%s: %s and %s do not overlap" % [at, str(all[i]), str(all[j])])
		menu.close()
		main._set_paused(false)
	main.settings.set_text_scale(1.0)
	TranslationServer.set_locale("en")
	menu.completion_code = ""
	rt._cleanup(main)


## The demo, end to end: the card and the menu call the code the same thing.
func _the_demo(a) -> void:
	var d = Demo.new()
	d._S = load("res://scripts/app/settings_service.gd")
	d._read_chapter_ids(a)
	d._pin(1)
	var main = d._boot(a, "user://saves_test_lo81_demo_%d" % Time.get_ticks_usec())
	if main == null:
		d._pin(-1)
		return
	main._dismiss_title()
	d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
	var card: Dictionary = d._pump_to_card(main)
	var found := RegEx.create_from_string(Demo.FS1).search(String(card.get("body", "")))
	a.is_true(found != null, "demo: the end card shows an FS1 code")
	var code := found.get_string() if found != null else ""
	var on_card := String(main.tr(SHIFT_LINE)) % code
	# T7 (10/12): the card puts the code on a line of its own, under the same
	# name; the pause menu keeps name and code on one line.
	var named := (String(main.tr(SHIFT_LINE)) % "").strip_edges() + "\n" + code
	a.is_true(String(card.get("body", "")).contains(named), "demo: the card names the code '%s'" % named.replace("\n", " / "))
	main.pause_menu.progress_code = main.progress_code()
	main.pause_menu.completion_code = main.stored_completion_code()
	main.pause_menu.open()
	a.equals(_line(main.pause_menu), on_card, "demo: the pause menu says the same line as the card")
	main.pause_menu.close()
	main._set_paused(false)
	d._detach(main)
	d._cleanup(main)
	d._pin(-1)
