extends RefCounted

## T16 (10/12/2026, Minh via System Asus): four of the seven things the T15
## stranger review of build 100 met (docs/reviews/T15-b100-stranger-review.md
## on claude/b100-candidate 544ceea). Written by Claude from that review and
## Minh's brief, before the code.
##
## Spec:
## N3 The demo end card's send line ("O send it - ...", pad "Y send it") has
##    its leading key drawn as a keycap, like the key row under it. The words
##    the tests and the form read (body_label.text) keep the plain "O ...";
##    only the drawing changes: the line's "O" gives way to blank room the
##    cap stands in, the cap shows once the typing reaches that line, and
##    the words after it do not overlap it. When the tab is refused and the
##    line becomes "note it down", no cap is left.
## N1 The opening's key line and the room's key row name the same keys:
##    the line says "the arrow keys or WASD" (every language keeps the
##    letters WASD), and the strip shows W A S D, then the four arrows, under
##    "move" (one stick on a pad). The strip still fits the 640 px screen.
## N2 The opening's goal line does not read as the 7-action counter: it says
##    where the three tasks are (top right, where the list is), and the counter
##    keeps its own word (ACTIONS / LƯỢT / 行動) in every language. The four
##    English lines stay inside lo77's budget (30 words, under 20 s).
## N5 The duty list (top right) gives each row the face's own line height:
##    in Japanese and Chinese (14 px for the 12 px faces) one row's kanji no
##    longer touch the next; Latin languages keep 12 px rows.

const Demo := preload("res://tests/test_demo_shift1.gd")
const FS1Card := preload("res://tests/test_fs1_end_card.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const WHERE_EN := "Walk with arrow keys or WASD."
const GOAL_EN := "Three tasks, top right. Then file the report."
const LANGS := ["de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const COUNTER_WORD := {"en": "ACTIONS", "vi": "LƯỢT", "ja": "行動"}

var _d = null
var _card = null


func run(a) -> void:
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._read_chapter_ids(a)
	_card = FS1Card.new()
	_card._d = _d
	_card._order = load("res://tests/test_shift_end_order.gd").new()
	InputGlyphs.pad = false
	_n1_n2_words(a)
	_n1_strip(a)
	_d._pin(1)
	_n3_send_key_cap(a)
	_d._pin(-1)
	_n5_duty_rows(a)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")


# ------------------------------------------------------ N1 + N2 words

func _n1_n2_words(a) -> void:
	var consts: Dictionary = load("res://scripts/app/main.gd").get_script_constant_map()
	a.equals(String(consts.get("OPENING_WHERE", "")), WHERE_EN, "N1: the key line names both key sets")
	a.equals(String(consts.get("OPENING_GOAL", "")), GOAL_EN, "N2: the goal line says where the three tasks are")
	for code in LANGS:
		TranslationServer.set_locale(code)
		var where := String(TranslationServer.translate(WHERE_EN))
		var goal := String(TranslationServer.translate(GOAL_EN))
		a.is_true(where != WHERE_EN, "[%s] N1: the key line is translated" % code)
		a.is_true(where.contains("WASD"), "[%s] N1: ...and keeps the letters WASD (%s)" % [code, where])
		a.is_true(goal != GOAL_EN, "[%s] N2: the goal line is translated" % code)
		var counter := String(TranslationServer.translate("ACTIONS"))
		a.is_true(not counter.is_empty() and not goal.contains(counter),
			"[%s] N2: the goal line does not use the counter's word '%s' (%s)" % [code, counter, goal])
		if COUNTER_WORD.has(code):
			a.equals(counter, COUNTER_WORD[code], "[%s] N2: the counter keeps its own word" % code)
	TranslationServer.set_locale("en")
	a.equals(String(TranslationServer.translate("ACTIONS")), "ACTIONS", "[en] N2: the counter's word")
	# The game shows them, in that order, as lines 2 and 3.
	var main = _d._boot(a, "user://saves_test_t16_words_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var lines: Array = main.opening_lines()
	a.is_true(lines.size() == 4 and String(lines[1]) == WHERE_EN and String(lines[2]) == GOAL_EN,
		"N1/N2: the opening shows the new lines second and third (%s)" % str(lines))
	_d._cleanup(main)


# ------------------------------------------------------ N1 strip

func _n1_strip(a) -> void:
	var main = _d._boot(a, "user://saves_test_t16_strip_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var canvas = main.hud.get_node("HudCanvas")
	var move: Array = (canvas.controls_strip_pairs()[0] as Array)[0]
	a.equals(String((canvas.controls_strip_pairs()[0] as Array)[1]), main.tr("move"), "N1 strip: the first pair is moving")
	for key in ["W", "A", "S", "D", "UP", "LEFT", "DOWN", "RIGHT"]:
		a.is_true(move.has(key), "N1 strip: the move keys include %s (%s)" % [key, str(move)])
	a.is_true(move.find("D") < move.find("UP"), "N1 strip: WASD first, then the arrows")
	var rect: Rect2 = canvas._controls_strip_plate(canvas._strip_total_width(canvas.get_theme_default_font()))
	a.is_true(rect.position.x >= 0.0 and rect.end.x <= 640.0, "N1 strip: the strip fits the screen (%s)" % str(rect))
	InputGlyphs.pad = true
	var on_pad: Array = (canvas.controls_strip_pairs()[0] as Array)[0]
	a.equals(on_pad, ["LS"], "N1 strip: on a pad, moving is one stick")
	InputGlyphs.pad = false
	_d._cleanup(main)


# ------------------------------------------------------ N3 send key cap

func _cap(panel) -> Dictionary:
	if not panel.has_method("lead_key_cap"):
		return {"missing": true}
	return panel.call("lead_key_cap")


func _n3_send_key_cap(a) -> void:
	for lang in ["", "vi", "ja"]:
		for on_pad in [false, true]:
			InputGlyphs.pad = on_pad
			var tag := "%s%s" % [lang if not lang.is_empty() else "en", " pad" if on_pad else ""]
			var main = _card._end_card(a, "t16cap_%s_%s" % [tag.replace(" ", "_"), str(on_pad)], lang)
			if main == null:
				continue
			var panel = main.dialogue
			var send: String = main._demo_send_line
			var key := "Y" if on_pad else "O"
			a.is_true(send.begins_with(key + " "), "[%s] N3: precondition, the send line starts with %s (%s)" % [tag, key, send])
			a.is_true(String(panel.body_label.text).split("\n").has(send), "[%s] N3: the words keep the plain line" % tag)
			var cap := _cap(panel)
			a.is_true(not cap.has("missing"), "[%s] N3: the panel says where it draws the send key's cap" % tag)
			a.equals(String(cap.get("key", "")), key, "[%s] N3: the cap is the %s key" % [tag, key])
			a.is_true(bool(cap.get("shown", false)), "[%s] N3: the cap shows once the words are out" % tag)
			var parsed_lines := String(panel.body_label.get_parsed_text()).split("\n")
			var drawn := ""
			for line in parsed_lines:
				if String(line).strip_edges() == send.substr(2).strip_edges() or String(line).ends_with(send.substr(1)):
					drawn = String(line)
			a.is_true(not drawn.is_empty() and not drawn.begins_with(key), "[%s] N3: the drawn line has no bare %s ('%s')" % [tag, key, drawn])
			var rect: Rect2 = cap.get("rect", Rect2())
			var font: Font = panel.body_label.get_theme_font("normal_font")
			var size: int = panel.body_label.get_theme_font_size("normal_font_size")
			var lead := drawn.substr(0, drawn.length() - drawn.lstrip(" ").length())
			var words_x := font.get_string_size(lead, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			a.is_true(rect.size.x >= 12.0 and rect.size.y >= 12.0, "[%s] N3: the cap is at least 12 px square (%s)" % [tag, str(rect)])
			a.is_true(rect.position.x >= 0.0 and rect.end.x + 2.0 <= words_x,
				"[%s] N3: the words after the cap leave it room (cap ends %.0f, words at %.0f)" % [tag, rect.end.x, words_x])
			# The cap is placed by the send line's first character. The suite
			# draws no frames, so the label has no line layout here and its y
			# cannot be read; the character it is hung from can. Its y on a
			# real frame is checked in the before/after shots (T16 review).
			var start := int(cap.get("start", -1))
			a.is_true(start > 0 and String(panel.body_label.get_parsed_text()).substr(start).begins_with(drawn),
				"[%s] N3: the cap hangs from the send line's first character (at %d)" % [tag, start])
			# While the words type in, the cap waits for its line.
			panel.body_label.visible_characters = 3
			a.is_true(not bool(_cap(panel).get("shown", true)), "[%s] N3: no cap before the typing reaches it" % tag)
			panel.body_label.visible_characters = -1
			# The tab is refused: the line becomes "note it down", the cap goes.
			if not on_pad:
				main.form_opener = func(_url: String) -> bool: return false
				main._on_card_form_requested()
				a.is_true(_cap(panel).is_empty(), "[%s] N3: tab refused, no cap is left" % tag)
			_d._cleanup(main)
	InputGlyphs.pad = false
	# The device changes on a card that is up: the cap follows (O -> Y).
	var main = _card._end_card(a, "t16cap_switch")
	if main != null:
		InputGlyphs.pad = true
		main.refresh_glyphs()
		a.equals(String(_cap(main.dialogue).get("key", "")), "Y", "N3: device change, the cap becomes Y")
		InputGlyphs.pad = false
		main.refresh_glyphs()
		a.equals(String(_cap(main.dialogue).get("key", "")), "O", "N3: ...and O again")
		# The next card lets the line go: nothing is redrawn for a card that has none.
		main.dialogue.present("SHIFT LOG", "Nothing here.")
		a.equals(String(main.dialogue.lead_key_line), "", "N3: a card without the send line clears it")
		_d._cleanup(main)
	# Any other card has no cap.
	var other = _d._boot(a, "user://saves_test_t16_plain_%d" % Time.get_ticks_usec())
	if other != null:
		other.dialogue.present("SHIFT LOG", "O send it - opens the form with the code filled in")
		a.is_true(_cap(other.dialogue).is_empty(), "N3: a card that is not the end card draws no cap")
		_d._cleanup(other)


# ------------------------------------------------------ N5 duty rows

func _n5_duty_rows(a) -> void:
	for lang in ["en", "vi", "ja", "zh_CN"]:
		var root := "user://saves_test_t16_duty_%s_%d" % [lang, Time.get_ticks_usec()]
		var s = SettingsService.new(root + "_settings.json")
		s.set_language(lang)
		s.save_settings()
		var main = _d._boot(a, root)
		if main == null:
			continue
		main._dismiss_title()
		var canvas = main.hud.get_node("HudCanvas")
		var label: Label = main.hud.duty_label
		var rows := String(label.text).split("\n").size()
		var size: int = label.get_theme_font_size("font_size")
		var font: Font = canvas.get_theme_default_font()
		a.is_true(canvas.has_method("duty_row_height"), "[%s] N5: the canvas says how tall a duty row is" % lang)
		if not canvas.has_method("duty_row_height"):
			_d._cleanup(main)
			continue
		var row: float = canvas.duty_row_height(font, size)
		if lang == "ja" or lang == "zh_CN":
			a.is_true(row >= float(size) + 1.0, "[%s] N5: CJK rows have air (%.0f >= %d)" % [lang, row, size + 1])
		else:
			a.equals(row, float(size), "[%s] N5: Latin rows keep %d px" % [lang, size])
		a.is_true(row >= font.get_height(size), "[%s] N5: a row is at least the face's own height" % lang)
		var plate: Rect2 = canvas.duty_plate_rect()
		a.equals(plate.size.y, rows * row + 8.0, "[%s] N5: the plate holds %d rows of %.0f px" % [lang, rows, row])
		# The rows as drawn, not only the plate: each one row height below the last.
		var tops: Array = canvas.duty_row_tops() if canvas.has_method("duty_row_tops") else []
		a.equals(tops.size(), rows, "[%s] N5: the canvas says where it draws each row" % lang)
		for i in range(1, tops.size()):
			a.equals(float(tops[i]) - float(tops[i - 1]), row, "[%s] N5: row %d starts one row height below row %d" % [lang, i + 1, i])
		a.is_true(plate.end.y <= 360.0, "[%s] N5: the plate stays on screen" % lang)
		_d._cleanup(main)
	FontFallbacks.apply("")
	TranslationServer.set_locale("en")
