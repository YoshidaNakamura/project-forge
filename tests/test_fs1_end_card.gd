extends RefCounted

## T7 (10/12/2026, Minh via System Asus): the demo's end card, so a stranger
## actually sends the FS1 code. Written by Claude from the spec in section 4
## of docs/store/itch-page-draft-10-12.md, before the code. Build 99 had 45
## plays and no FS1 code from anyone outside the studio.
##
## Spec:
## (1) The code stands on its own line, drawn at 24 px (twice the 12 px Forge
##     Pixel face; 15/18 px break it), its groups apart: "FS1 - KGSG - 743A".
##     The line above it names it with the end card's own words
##     (SHIFT_ONE_CODE_LINE, no new string). body_label.text keeps the code as
##     the form wants it (FS1-KGSG-743A); only the drawing spaces it.
##     The card's box makes room for the tall line, in every language and at
##     every text size, clear of the key row.
## (2) The card's main line is "O send it - opens the form with the code
##     filled in" (pad: Y). The "note it down" line is not on the card until
##     the tab fails to open; then it takes the send line's place. A tab that
##     opens changes nothing.
## (4) The code is written to progress.json the moment a report is accepted
##     (REPORT FILED), not when the end card shows: a tab closed on the
##     REPORT FILED card comes back with the code in SETTINGS and in what the
##     pause menu shows, and the end card after it shows that same code.
##     The full game (not the demo) is unchanged.
## (5) The new line exists in all nine languages, each starting with the O key.

const Demo := preload("res://tests/test_demo_shift1.gd")
const Order := preload("res://tests/test_shift_end_order.gd")
const FairPlay := preload("res://tests/test_story_fair_play.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const CompletionCode := preload("res://scripts/app/completion_code.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")
## Called through a plain variable, so the suite still parses (and fails
## by assertion) against a panel that lacks the new helpers.
var _panel_script: Variant = DialoguePanelScript
const FS1 := "FS1-[0-9A-Z]{4}-[0-9A-Z]{4}"
const SEND_EN := "O send it - opens the form with the code filled in"
const NOTE_EN := "Note it down, then type it into the feedback form on the game's page."
const LANGS := ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]

var _d = null
var _order = null


func run(a) -> void:
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._read_chapter_ids(a)
	_order = Order.new()
	InputGlyphs.pad = false
	_constants(a)
	_translations(a)
	_d._pin(1)
	_recorded_at_filing(a)
	_card_lines(a)
	_blocked_tab(a)
	_pad_line(a)
	_fits(a)
	_device_follows(a)
	_main_joins_group(a)
	_device_change_under_veil(a)
	_write_failed(a)
	_d._pin(0)
	_full_game_unchanged(a)
	_d._pin(-1)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")


func _send(main) -> String:
	return String(main.get_script().get_script_constant_map().get("FORM_SEND_LINE", "<no FORM_SEND_LINE>"))


func _constants(a) -> void:
	var consts: Dictionary = load("res://scripts/app/main.gd").get_script_constant_map()
	a.equals(String(consts.get("FORM_SEND_LINE", "")), SEND_EN, "main.FORM_SEND_LINE is the card's send line")
	var panel_consts: Dictionary = (_panel_script as GDScript).get_script_constant_map()
	a.equals(int(panel_consts.get("CODE_SIZE", 0)), 24, "the code line is drawn at 24 px")
	a.equals(int(panel_consts.get("CODE_SIZE", 1)) % 12, 0, "...a multiple of the 12 px face")
	a.equals(_drawn("FS1-KGSG-743A"), "FS1 - KGSG - 743A", "the code is drawn with its groups apart")


func _translations(a) -> void:
	for code in LANGS:
		TranslationServer.set_locale(code)
		var said := String(TranslationServer.translate(SEND_EN))
		if code != "en":
			a.is_true(said != SEND_EN, "[%s] the send line is translated" % code)
		a.is_true(said.begins_with("O "), "[%s] the send line starts with the O key: %s" % [code, said])
	TranslationServer.set_locale("en")


# ------------------------------------------------------ helpers

## Shift one worked as the game files it; returns the hypothesis to file.
func _ready_to_file(main) -> String:
	main._dismiss_title()
	_order._drain_to_room(main)
	var chain: Array = FairPlay.chain_actions(main.content)
	chain.reverse()
	for action in chain:
		main.commit_interaction(InteractionResult.from_content(action))
		_order._drain_to_room(main)
	var canonical: String = _order._canonical(main)
	_order._fill_board(main, canonical)
	return canonical


## Boot the demo, file shift one with report 1, stop on the end card.
func _end_card(a, tag: String, lang := ""):
	var root := "user://saves_test_fs1_card_%s_%d" % [tag, Time.get_ticks_usec()]
	# The game reads its language from settings at boot (main.gd applies it
	# and resets the locale), so a locale set before boot is not enough
	# (T13, Copilot finding 1: the fit loop measured English nine times).
	if not lang.is_empty():
		var s = SettingsService.new(root + "_settings.json")
		s.set_language(lang)
		s.save_settings()
	var main = _d._boot(a, root)
	if main == null:
		return null
	main._dismiss_title()
	_d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
	_d._pump_to_card(main)
	a.is_true(main._demo_end_up, "[%s] precondition: the demo end card is up" % tag)
	main.dialogue._finish_reveal()
	main.dialogue._veiling = false
	return main


func _drawn(code: String) -> String:
	var script: GDScript = _panel_script
	for m in script.get_script_method_list():
		if String(m["name"]) == "code_drawn":
			return String(script.call("code_drawn", code))
	return "<no code_drawn()>"


func _code_line(panel) -> String:
	if not panel.has_method("code_line"):
		return "<no code_line()>"
	return String(panel.call("code_line"))


func _code_on(body: String) -> String:
	var found := RegEx.create_from_string(FS1).search(body)
	return found.get_string() if found != null else ""


func _lines(body: String) -> PackedStringArray:
	return body.split("\n")


# ------------------------------------------------------ (4) record at filing

func _recorded_at_filing(a) -> void:
	var root := "user://saves_test_fs1_filed_%d" % Time.get_ticks_usec()
	var main = _d._boot(a, root)
	if main == null:
		return
	var hyp := _ready_to_file(main)
	a.equals(String(main.progress.shift_one_code()), "", "filing: no code before the report")
	var filed: Dictionary = main.submit_report(hyp)
	a.is_true(bool(filed.get("ok", false)), "filing: precondition - the report is accepted (%s)" % str(filed.get("error", "")))
	var code := String(main.progress.shift_one_code())
	a.is_true(RegEx.create_from_string("^" + FS1 + "$").search(code) != null,
		"filing: the code is kept the moment the report is accepted (got '%s')" % code)
	var back: Dictionary = CompletionCode.decode_shift_one(code)
	a.is_true(bool(back.get("ok", false)), "filing: the kept code checks")
	var reports: Array = main.content.get("reports", [])
	var index := -1
	for i in reports.size():
		if String((reports[i] as Dictionary).get("id", "")) == hyp:
			index = i
	a.equals(int(back.get("report", -2)), index, "filing: the code names the report filed")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(main.progress._path))
	a.is_true(typeof(raw) == TYPE_DICTIONARY and String((raw as Dictionary).get("shift_one_code", "")) == code,
		"filing: progress.json holds the code already")
	_d._shutdown(main)  # the tab closes on the REPORT FILED card

	# Reopened: SETTINGS on the title shows it.
	var title_in = _d._boot(a, root)
	if title_in == null:
		return
	title_in._open_settings_from_title()
	a.equals(String(title_in.pause_menu.completion_code), code, "reopened: SETTINGS on the title shows the code")
	_d._shutdown(title_in)

	# Reopened: CONTINUE lands on REPORT FILED; the pause code is there; the
	# end card after it shows the same code.
	var back_in = _d._boot(a, root)
	if back_in == null:
		return
	back_in._dismiss_title()
	var filed_title := String((back_in.content.get("conclusion_copy", {}) as Dictionary).get("title", ""))
	a.equals(String(back_in.dialogue.speaker_label.text), filed_title, "reopened: CONTINUE shows the REPORT FILED card")
	a.equals(String(back_in.stored_completion_code()), code, "reopened: on REPORT FILED, the pause menu's code is the kept code")
	_d._pump_to_card(back_in)
	a.is_true(back_in._demo_end_up, "reopened: the end card follows")
	a.equals(_code_on(String(back_in.dialogue.body_label.text)), code, "reopened: ...with the code kept at filing")
	_d._cleanup(back_in)


# ------------------------------------------------------ (1) + (2) the lines

func _card_lines(a) -> void:
	var main = _end_card(a, "lines")
	if main == null:
		return
	var body := String(main.dialogue.body_label.text)
	var code := _code_on(body)
	a.is_true(not code.is_empty(), "card: an FS1 code is on the card")
	var lines := _lines(body)
	var at := lines.find(code)
	a.is_true(at >= 0, "card: the code stands alone on its own line")
	var label: String = (main.tr(main.SHIFT_ONE_CODE_LINE) % "").strip_edges()
	a.is_true(at > 0 and String(lines[at - 1]) == label, "card: the line above it names it (%s)" % label)
	var send: String = main.tr(_send(main))
	a.is_true(lines.has(send), "card: the send line is on the card")
	a.is_true(at >= 0 and lines.find(send) > at, "card: ...under the code")
	a.is_true(not body.contains(main.tr(main.COMPLETION_CODE_HINT)), "card: no 'note it down' line while the tab has not failed")
	var parsed := String(main.dialogue.body_label.get_parsed_text())
	a.is_true(parsed.contains(_drawn(code)), "card: the code is drawn with its groups apart")
	a.equals(_code_line(main.dialogue), _drawn(code), "card: the panel says which line it draws large")
	a.equals(String(main._card_form_code), code, "card: the form still gets the code as the checker reads it")
	_d._cleanup(main)

	# A card with no code draws nothing large.
	var plain_root := "user://saves_test_fs1_plain_%d" % Time.get_ticks_usec()
	var other = _d._boot(a, plain_root)
	if other != null:
		other.dialogue.present("SHIFT LOG", "Nothing here.\nFS1 is a word in a sentence FS1-KGSG-743A.")
		a.equals(_code_line(other.dialogue), "", "a code inside a sentence is not drawn large")
		_d._cleanup(other)


func _blocked_tab(a) -> void:
	for opened in [false, true]:
		var main = _end_card(a, "tab_%s" % str(opened))
		if main == null:
			continue
		var before := String(main.dialogue.body_label.text)
		var code := _code_on(before)
		var asked: Array = []
		main.form_opener = func(url: String) -> bool:
			asked.append(url)
			return opened
		main._on_card_form_requested()
		a.equals(asked.size(), 1, "tab %s: O asks for the tab once" % str(opened))
		var after := String(main.dialogue.body_label.text)
		var send: String = main.tr(_send(main))
		var note: String = main.tr(main.COMPLETION_CODE_HINT)
		if opened:
			a.equals(after, before, "tab opened: the card's words stay as they were")
			a.equals(String(main.dialogue.form_pair), main.tr(main.FORM_KEY), "tab opened: the pair still says open")
		else:
			a.is_true(_lines(after).has(note), "tab blocked: the 'note it down' line is on the card")
			a.is_true(not _lines(after).has(send), "tab blocked: ...in place of the send line")
			a.is_true(_lines(after).find(note) > _lines(after).find(code), "tab blocked: ...under the code")
			a.equals(_code_on(after), code, "tab blocked: the same code stays")
			a.equals(_code_line(main.dialogue), _drawn(code), "tab blocked: still drawn large")
			a.equals(String(main.dialogue.form_pair), main.tr(main.FORM_BLOCKED), "tab blocked: the pair says no tab opened")
			a.equals(main.dialogue.body_label.visible_characters, -1, "tab blocked: the new words show at once, not typed again")
			# A second failed try does not stack a second note.
			main._on_card_form_requested()
			var twice := String(main.dialogue.body_label.text)
			a.equals(twice.count(note), 1, "tab blocked twice: one note line")
		_d._cleanup(main)
	# The device changes on the press itself (pad Y on a keyboard card): the
	# line the card wrote still gives way to "note it down".
	for start_pad in [false, true]:
		InputGlyphs.pad = start_pad
		var main = _end_card(a, "switch_%s" % str(start_pad))
		if main == null:
			continue
		InputGlyphs.pad = not start_pad
		main.form_opener = func(_url: String) -> bool: return false
		main._on_card_form_requested()
		var after := String(main.dialogue.body_label.text)
		a.is_true(_lines(after).has(main.tr(main.COMPLETION_CODE_HINT)),
			"device switched at the press (pad %s -> %s): 'note it down' still replaces the send line" % [str(start_pad), str(not start_pad)])
		a.equals(after.count(" - opens the form"), 0, "device switched: no send line left")
		_d._cleanup(main)
	InputGlyphs.pad = false
	# The tall code line keeps the label's 1 px top margin inside the box.
	var fit = _end_card(a, "margin")
	if fit != null:
		var panel = fit.dialogue
		var rect: Rect2 = panel._ceremony_body_rect()
		var font: Font = panel.body_label.get_theme_font("normal_font")
		var size: int = panel.body_label.get_theme_font_size("normal_font_size")
		var content: float = DialoguePanelScript.lines_height(font, String(panel.body_label.get_parsed_text()), size, rect.size.x) \
			+ DialoguePanelScript.line_height(font, 24) - DialoguePanelScript.line_height(font, size)
		a.is_true(rect.size.y >= content + 2.0, "the body box keeps 2 px over its words (%.0f >= %.0f)" % [rect.size.y, content + 2.0])
		_d._cleanup(fit)


func _pad_line(a) -> void:
	InputGlyphs.pad = true
	for code in ["en", "vi", "ja", "zh_CN"]:
		TranslationServer.set_locale(code)
		var main = _end_card(a, "pad_" + code)
		if main != null:
			var body := String(main.dialogue.body_label.text)
			var want: String = InputGlyphs.key("O") + String(main.tr(_send(main))).substr(1)
			a.is_true(_lines(body).has(want), "[%s] pad: the send line names Y (%s)" % [code, want])
			_d._cleanup(main)
	TranslationServer.set_locale("en")
	InputGlyphs.pad = false


func _fits(a) -> void:
	for code in LANGS:
		for scale in [1.0, 1.25, 1.5]:
			var main = _end_card(a, "fit_%s_%s" % [code, str(scale)], code)
			if main == null:
				continue
			FontFallbacks.apply("" if code == "en" else code)
			a.equals(TranslationServer.get_locale(), code, "[%s x%s] the card is built in that language" % [code, str(scale)])
			a.is_true(String(main.dialogue.body_label.text).contains(String(main.tr(_send(main)))) \
				and (code == "en" or not String(main.dialogue.body_label.text).contains(SEND_EN)),
				"[%s x%s] the card's send line is the translated one" % [code, str(scale)])
			var panel = main.dialogue
			panel.set_text_scale(scale)
			var rect: Rect2 = panel._ceremony_body_rect()
			var font: Font = panel.body_label.get_theme_font("normal_font")
			var size: int = panel.body_label.get_theme_font_size("normal_font_size")
			var parsed := String(panel.body_label.get_parsed_text())
			var need: float = DialoguePanelScript.lines_height(font, parsed, size, rect.size.x) \
				+ DialoguePanelScript.line_height(font, 24) - DialoguePanelScript.line_height(font, size)
			a.is_true(rect.size.y + 0.5 >= need,
				"[%s x%s] the body box holds the tall code line (%.0f >= %.0f)" % [code, str(scale), rect.size.y, need])
			a.is_true(rect.position.y + rect.size.y <= DialoguePanelScript.CEREMONY_KEY.position.y,
				"[%s x%s] the body ends above the key row" % [code, str(scale)])
			a.is_true(rect.position.y >= DialoguePanelScript.CEREMONY_BODY_CEILING,
				"[%s x%s] the body stays under the ceiling" % [code, str(scale)])
			_d._cleanup(main)
	FontFallbacks.apply("")
	TranslationServer.set_locale("en")


# ------------------------------------------------------ T13 (2): device change

## The device changes while the card is up: the send line follows it (the
## input watch calls refresh_glyphs on the group), and a blocked tab still
## swaps that line for "note it down".
func _device_follows(a) -> void:
	for start_pad in [false, true]:
		InputGlyphs.pad = start_pad
		var main = _end_card(a, "follow_%s" % str(start_pad))
		if main == null:
			continue
		var tag := "pad %s -> %s" % [str(start_pad), str(not start_pad)]
		InputGlyphs.pad = not start_pad
		# What input_device_watch's call_group reaches. The suite's mains are
		# not inside a running tree, so the group call is checked by source
		# below and made here by hand.
		_refresh(main)
		var want: String = InputGlyphs.key("O") + String(main.tr(_send(main))).substr(1)
		var lines := _lines(String(main.dialogue.body_label.text))
		a.is_true(lines.has(want), "[%s] the send line follows the device (%s)" % [tag, want])
		main.form_opener = func(_url: String) -> bool: return false
		main._on_card_form_requested()
		var after := _lines(String(main.dialogue.body_label.text))
		a.is_true(after.has(main.tr(main.COMPLETION_CODE_HINT)), "[%s] a blocked tab after the change still shows 'note it down'" % tag)
		a.is_true(not after.has(want), "[%s] ...in place of the send line" % tag)
		# Changing back after the swap leaves "note it down" alone.
		InputGlyphs.pad = start_pad
		_refresh(main)
		a.is_true(_lines(String(main.dialogue.body_label.text)).has(main.tr(main.COMPLETION_CODE_HINT)),
			"[%s] changing back keeps 'note it down'" % tag)
		_d._cleanup(main)
	InputGlyphs.pad = false


func _refresh(main) -> void:
	if main.has_method("refresh_glyphs"):
		main.call("refresh_glyphs")
	main.dialogue.refresh_glyphs()


## A device change while the cover steps in does not show the words early:
## they wait for the cover and then type as always (review of f9ed237).
func _device_change_under_veil(a) -> void:
	var main = _end_card(a, "veil")
	if main == null:
		return
	main.dialogue._veiling = true
	main.dialogue.body_label.visible_characters = 0
	InputGlyphs.pad = true
	_refresh(main)
	a.equals(main.dialogue.body_label.visible_characters, 0, "device change under the cover: the words stay hidden")
	a.is_true(_lines(String(main.dialogue.body_label.text)).has(InputGlyphs.key("O") + String(main.tr(_send(main))).substr(1)),
		"device change under the cover: ...and the line is already the pad's")
	InputGlyphs.pad = false
	main.dialogue._veiling = false
	_d._cleanup(main)


## main joins the glyph group in _ready, so the watch's call reaches it.
func _main_joins_group(a) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/app/main.gd")
	var at := source.find("func _ready() -> void:")
	var body := source.substr(at, 400) if at >= 0 else ""
	a.is_true(body.contains("add_to_group(InputGlyphs.GROUP)"), "main joins the input-glyph group in _ready")


# ------------------------------------------------------ T13 (3): a failed write

## A progress store that refuses every write.
class RefusingProgress extends ProgressService:
	var refuse := true
	func _write_progress_file(text: String) -> Dictionary:
		if refuse:
			return {"ok": false, "error": "refused on purpose by test_fs1_end_card"}
		return super(text)


## The code minted at filing could not be written: the player is told (the
## banner a failed checkpoint uses), and the next chance to write it (the
## end card) writes it.
func _write_failed(a) -> void:
	var root := "user://saves_test_fs1_refuse_%d" % Time.get_ticks_usec()
	var main = _d._boot(a, root)
	if main == null:
		return
	var path: String = main.progress._path
	var refusing := RefusingProgress.new(path)
	main.progress = refusing
	main._web_override = 1
	var hyp := _ready_to_file(main)
	var filed: Dictionary = main.submit_report(hyp)
	a.is_true(bool(filed.get("ok", false)), "refused: precondition - the report is accepted")
	var code := String(refusing.shift_one_code())
	a.is_true(not code.is_empty(), "refused: the code is still kept in memory")
	a.is_true(main.recovery_notice != null and main.recovery_notice.visible,
		"refused: the player is told the save was not kept")
	var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	a.is_true(typeof(on_disk) != TYPE_DICTIONARY or String((on_disk as Dictionary).get("shift_one_code", "")) != code,
		"refused: precondition - the code is not on disk")
	# Storage works again: the end card writes the kept code.
	refusing.refuse = false
	_d._pump_to_card(main)
	a.is_true(main._demo_end_up, "refused: the end card comes up")
	a.equals(_code_on(String(main.dialogue.body_label.text)), code, "refused: the card shows the code kept at filing")
	var later: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	a.is_true(typeof(later) == TYPE_DICTIONARY and String((later as Dictionary).get("shift_one_code", "")) == code,
		"refused then working: the end card writes the code to progress.json")
	_d._cleanup(main)
	# The service says when a write failed.
	var direct := RefusingProgress.new("user://test_fs1_refuse_direct_%d.json" % Time.get_ticks_usec())
	var said: Variant = direct.call("record_shift_one_code", "FS1-KGSG-743A")
	a.is_true(typeof(said) == TYPE_DICTIONARY and not bool((said as Dictionary).get("ok", true)),
		"record_shift_one_code answers the failed write")
	a.is_true(direct.has_method("unsaved") and bool(direct.call("unsaved")), "the service knows the code is not on disk")
	direct.refuse = false
	direct.record_shift_one_code("FS1-KGSG-743A")
	a.is_true(direct.has_method("unsaved") and not bool(direct.call("unsaved")), "...until a write works")
	direct.clear()


# ------------------------------------------------------ the full game

func _full_game_unchanged(a) -> void:
	var root := "user://saves_test_fs1_full_%d" % Time.get_ticks_usec()
	var main = _d._boot(a, root)
	if main == null:
		return
	var hyp := _ready_to_file(main)
	var filed: Dictionary = main.submit_report(hyp)
	a.is_true(bool(filed.get("ok", false)), "full game: precondition - the report is accepted")
	a.equals(String(main.progress.shift_one_code()), "", "full game: filing keeps no demo code")
	_d._cleanup(main)
