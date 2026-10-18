extends RefCounted

## Authored text has to fit the box that shows it.
##
## Nothing warns you when it does not. A Label with autowrap simply stops
## drawing at its bottom edge, so an over-long clue body loses its last sentence
## in the shipped build and reads as if the writer trailed off. Every clue body
## in all three chapters was being cut off on the case board before this test
## existed - on the one surface the game is about reading evidence on.
##
## So: measure every authored string against the panel that presents it, using
## the real geometry from the scene and the real font metrics, and fail loudly
## rather than truncating in front of a player.

const CHAPTER_LIST_PATH := "res://content/chapters.json"
const SettingsService := preload("res://scripts/app/settings_service.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")
const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
const ReportCanvas := preload("res://scripts/ui/report_canvas.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")

## The header the report panel prints above the selected conclusion.
const REPORT_HEADER := "CONCLUSION 1 OF 2  (LEFT / RIGHT to change)"

# A little slack, because font metrics and the engine's own line breaking can
# disagree by a pixel or two. Not enough to hide a lost line.
const TOLERANCE_PX := 2.0

## The dialogue box and the ceremony column scale with the TEXT SIZE setting
## (R3-09): every line is measured at each step, at the size the panel would
## set - 12 px at 100%, and roundi(12 * scale) past it.
const AUTHORED_SIZE := 12.0


## The language being measured: every check runs once per language the game
## offers (SettingsService.available_codes - English alone until an overlay
## ships), its story text read through that language's overlay and its
## interface through tr(), at every text size.
var _locale := "en"


func run(a) -> void:
	var offered: Array = SettingsService.new("user://text_fits_%d.json" % Time.get_ticks_usec()).available_codes()
	for code in offered:
		_locale = String(code)
		TranslationServer.set_locale(_locale)
		_run_locale(a if _locale == SettingsService.SOURCE_LANGUAGE else LocaleAssertions.new(a, _locale))
	_locale = SettingsService.SOURCE_LANGUAGE
	TranslationServer.set_locale(_locale)


## The suite's assertions, each message led by the language it failed in.
class LocaleAssertions:
	extends RefCounted
	var inner
	var prefix := ""

	func _init(assertions, locale: String) -> void:
		inner = assertions
		prefix = "[%s] " % locale

	func is_true(value: bool, message: String) -> void:
		inner.is_true(value, prefix + message)

	func equals(actual: Variant, expected: Variant, message: String) -> void:
		inner.equals(actual, expected, prefix + message)

	func has_key(value: Dictionary, key: String, message: String) -> void:
		inner.has_key(value, key, prefix + message)


func _run_locale(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree")
	if tree == null:
		return

	var dialogue_box := _measure_label(tree, "res://scenes/ui/dialogue_panel.tscn", "BodyLabel")
	# The box lays its body out at run time (dialogue_panel.column_width and
	# box_height): a MEASURE-wide reading column in a box that grows for a
	# long line, or the whole box - narrower beside a face - for a text too
	# long for it. _check_dialogue derives each line's column from the
	# speaker Main presents it under.
	if dialogue_box.has("font"):
		dialogue_box["label"] = "the dialogue box's reading column"
	var evidence_box := _measure_label(tree, "res://scenes/ui/case_board.tscn", "EvidenceText")
	var report_box := _measure_label(tree, "res://scenes/ui/report_panel.tscn", "HypothesisLabel")
	var title_box := _measure_label(tree, "res://scenes/ui/case_board.tscn", "Title")
	_check_board_rows(a, tree)
	a.is_true(dialogue_box.has("font"), "Dialogue body label should be measurable")
	a.is_true(evidence_box.has("font"), "Case board evidence label should be measurable")
	a.is_true(report_box.has("font"), "Report hypothesis label should be measurable")
	if not dialogue_box.has("font") or not evidence_box.has("font") or not report_box.has("font"):
		return
	# The endings, the sign-off and every shift's closing card are shown as a
	# ceremony: the body in a centred column, not in the dialogue box. They
	# used to be measured against the dialogue box, which is wider and lower -
	# a card could fit the test and still lose its last line on screen.
	# The column keeps its rect at every text size (the title and the key row
	# stand above and below it); only the words grow, so _check_ceremony
	# measures each card at each size.
	var ceremony_box := dialogue_box.duplicate()
	var ceremony_rect: Rect2 = DialoguePanelScript.CEREMONY_BODY
	ceremony_box["width"] = ceremony_rect.size.x
	ceremony_box["height"] = ceremony_rect.size.y
	ceremony_box["label"] = "dialogue_panel.gd CEREMONY_BODY"

	for chapter_path in _chapter_paths():
		var chapter: Dictionary = _load_json(String(chapter_path))
		if chapter.is_empty():
			a.is_true(false, "Chapter should load: %s" % chapter_path)
			continue
		var id := String(chapter.get("id", chapter_path))

		# Each line under the speaker Main presents it with (main.gd): the
		# briefing under its recorded voice, an action's text as a SHIFT LOG
		# line, a threshold under its NPC, the conclusion under its title.
		var briefing: Dictionary = chapter.get("briefing", {})
		_check_dialogue(a, dialogue_box, id, "briefing", String(briefing.get("text", "")),
			String(briefing.get("speaker", "")))
		# The time rule, on its own page (R4-08), at its widest number.
		_check_dialogue(a, dialogue_box, id, "time rule",
			String(briefing.get("time_rule", "")).replace("{actions}", "99"), "HOW THE SHIFT RUNS")

		for interaction in chapter.get("interactions", []):
			var action := interaction as Dictionary
			_check_dialogue(a, dialogue_box, id, "interaction %s" % str(action.get("id", "")),
				String(action.get("text", "")), "SHIFT LOG")

		for threshold in chapter.get("thresholds", []):
			var moment := threshold as Dictionary
			_check_dialogue(a, dialogue_box, id, "threshold %s" % str(moment.get("id", "")),
				String(moment.get("npc_line", "")), String(moment.get("npc_speaker", "MARA")))

		var conclusion: Dictionary = chapter.get("conclusion_copy", {})
		_check_dialogue(a, dialogue_box, id, "conclusion", "\n\n".join([
			String(conclusion.get("body", "")),
			String(conclusion.get("command_line", "")),
			String(conclusion.get("npc_line", conclusion.get("mara_line", ""))),
		]), String(conclusion.get("title", "")))

		# The closing card carries its own body plus the invitation to the next
		# shift. The last chapter has no next shift and is measured separately.
		var closing: Dictionary = chapter.get("chapter_end", {})
		_check_ceremony(a, ceremony_box, id, "chapter end", "%s\n\n%s" % [
			String(closing.get("body", "")), String(closing.get("continue_line", "")),
		])

		for clue in chapter.get("clues", []):
			var evidence := clue as Dictionary
			_check(a, evidence_box, id, "clue %s" % str(evidence.get("id", "")),
				String(evidence.get("body", "")))

		# The report panel now prints the chapter's question and a header above
		# whichever conclusion is selected, so all three have to fit together.
		var question := String(chapter.get("central_question", ""))
		for report in chapter.get("reports", []):
			var hypothesis := report as Dictionary
			_check(a, report_box, id, "report %s" % str(hypothesis.get("id", "")),
				"%s\n\n%s\n\n%s" % [question, REPORT_HEADER, String(hypothesis.get("label", ""))])

		# The case board wears the question as its title, which is a single
		# unwrapped line - so every chapter's question has to hold that line.
		if title_box.has("font"):
			var title_font: Font = title_box["font"]
			var width: float = title_font.get_string_size(
				question, HORIZONTAL_ALIGNMENT_LEFT, -1, int(title_box["font_size"])
			).x
			a.is_true(
				width <= float(title_box["width"]) + TOLERANCE_PX,
				"%s: central_question needs %dpx of title but the board gives %dpx" % [
					id, int(width), int(title_box["width"]),
				]
			)

	_check_closing_run(a, dialogue_box, ceremony_box)
	_check_endings(a, tree, ceremony_box)
	_check_held_initials(a, dialogue_box)
	_check_key_row_reserve(a, dialogue_box)
	var warning_box := _measure_label(tree, "res://scenes/ui/report_panel.tscn", "ReviewWarning")
	a.is_true(warning_box.has("font"), "Report warning label should be measurable")
	if warning_box.has("font"):
		# The board and the report at every text size (R4): the worst warning
		# each chapter can put up, and the longest step its FILE pane can
		# name, come from Main.
		var worst := _check_readiness(a, tree, warning_box)
		_check_board_scales(a, tree, worst)
		_check_report_scales(a, tree, worst)


const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


## The report's warning box holds why a conclusion is not ready (R3-01), and
## the worst case is second zero: the shift not begun, every clue uncollected,
## every slot short - three lines. Each chapter's, for each of its conclusions,
## with the chain line at the longest step the chapter can name, has to fit.
## Built through Main, since the lines are Main's (report_readiness).
## Returns, by chapter id, those warnings ("warnings") and the longest step
## ("step"), for the checks at every text size.
func _check_readiness(a, tree: SceneTree, box: Dictionary) -> Dictionary:
	var worst := {}
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test("user://saves_test_fit_%d" % Time.get_ticks_usec())
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	var checked := 0
	while true:
		for _step in 12:
			if main.dialogue == null or not main.dialogue.visible:
				break
			main.dialogue.dismiss()
			main._on_dialogue_dismissed()
		var id := String(main.content.get("id", ""))
		var longest_step := ""
		# And the widest, for the FILE pane's "next:" line.
		var widest_step := ""
		var font: Font = box["font"]
		for entry in main.content.get("interactions", []):
			var words: String = main._step_words(entry)
			if words.length() > longest_step.length():
				longest_step = words
			if font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x \
					> font.get_string_size(widest_step, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x:
				widest_step = words
		var warnings: Array = []
		for report in main.content.get("reports", []):
			var report_id := String((report as Dictionary).get("id", ""))
			var state: Dictionary = main.report_readiness(report_id)
			a.equals(state.get("ok", true), false, "%s: %s is not ready at second zero" % [id, report_id])
			var lines: Array = (state.get("lines", []) as Array).duplicate()
			if not lines.is_empty() and String(lines[0]).begins_with("The shift is not done"):
				lines[0] = main.CHAIN_LINE % longest_step
			a.is_true(lines.size() <= 3, "%s: %s's readiness is at most three lines (%d)" % [id, report_id, lines.size()])
			_check(a, box, id, "readiness for %s" % report_id, "\n".join(PackedStringArray(lines)))
			warnings.append("\n".join(PackedStringArray(lines)))
		worst[id] = {"warnings": warnings, "step": widest_step}
		checked += 1
		if not main.advance_to_next_chapter():
			break
	a.equals(checked, main.chapter_paths.size(), "Every registered chapter's readiness text was measured")
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	tree.root.remove_child(main)
	main.free()
	return worst


## A line that would run under the ENTER cap gets the key row's room (R3-08's
## leftovers, b): built here, since no authored line needs it today - six
## short lines and a long one, at 100%: the floor box holds them only at its
## full width, and the seventh line crosses the cap's rows. The body then
## ends above the cap, and the box grows by the key row to hold it.
func _check_key_row_reserve(a, box: Dictionary) -> void:
	var font: Font = box["font"]
	var size := int(AUTHORED_SIZE)
	var available: float = DialoguePanelScript.BODY_RIGHT - DialoguePanelScript.BODY_LEFT_PLAIN
	var keys_x: float = DialoguePanelScript.keys_left(font)
	var left: float = DialoguePanelScript.column_left(available, available)
	# A last line long enough to end past the cap, short enough to stay one
	# line at the full width - in words, so the MEASURE column has to wrap it.
	var long_line := "W"
	while left + font.get_string_size(long_line + " W", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x < available + left - 2.0 \
			and left + font.get_string_size(long_line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= keys_x:
		long_line += " W"
	var text := "x\nx\nx\nx\nx\nx\n" + long_line
	var laid: Dictionary = DialoguePanelScript.fit(font, text, size, available, 1.0)
	a.equals(laid["width"], available, "The seven-line text takes the box's full width")
	a.is_true(left + font.get_string_size(long_line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > keys_x,
		"...and its last line ends past the ENTER cap's left edge (%d)" % int(keys_x))
	a.is_true(float(laid["reserve"]) > 0.0, "A last line under the cap reserves the key row")
	var cap: Vector2 = DialoguePanelScript.cap_rows(font, size, float(laid["box"]))
	a.is_true(DialoguePanelScript.BODY_TOP + float(laid["body"]) <= cap.x,
		"...so the body ends above the cap's rows (%d, cap at %d)" % [int(DialoguePanelScript.BODY_TOP + float(laid["body"])), int(cap.x)])
	a.is_true(float(laid["body"]) >= DialoguePanelScript.lines_height(font, text, size, float(laid["width"])),
		"...and still holds every line")
	a.equals(laid["box"], 7.0 * 12.0 + DialoguePanelScript.BODY_PAD + 12.0 + DialoguePanelScript.KEY_ROW_PAD,
		"The box grew by the lines, its padding and the key row")


## "I. Ilyan" is one name (studio review, BUG-02): the writing joins an
## initial to its name with a no-break space, the face has a glyph for it,
## and the text server never breaks a line there, at any width.
func _check_held_initials(a, box: Dictionary) -> void:
	var font: Font = box["font"]
	a.is_true(font.has_char(0xA0), "The pixel face has a no-break space")
	var ts := TextServerManager.get_primary_interface()
	var held := 0
	for path in _chapter_paths():
		var text := FileAccess.get_file_as_string(String(path))
		var at := text.find("I.\u00a0")
		while at >= 0:
			held += 1
			# The sentence around it, as the panel would lay it out.
			var start := maxi(0, at - 60)
			var sample := text.substr(start, 90)
			var nbsp := at - start + 2
			var rid := ts.create_shaped_text()
			ts.shaped_text_add_string(rid, sample, font.get_rids(), int(box["font_size"]))
			for width in range(30, 400, 7):
				var breaks: PackedInt32Array = ts.shaped_text_get_line_breaks(rid, float(width))
				for k in range(1, breaks.size(), 2):
					a.is_true(breaks[k] != nbsp + 1 and breaks[k] != nbsp,
						"%s: a line breaks between the initial and the name at %d px" % [path, width])
			ts.free_rid(rid)
			at = text.find("I.\u00a0", at + 3)
	a.is_true(held >= 2, "The countersign's initial is held to its name (%d)" % held)
	# And nothing still writes it with a breaking space.
	for path in _chapter_paths():
		var text := FileAccess.get_file_as_string(String(path))
		a.is_true(not text.contains("I. Ilyan") and not text.contains("I. ILYAN"),
			"%s: 'I. Ilyan' is written with a no-break space" % path)


## The end of the run is a sequence of cards, not one card: the closing body,
## then one card per conclusion the player filed, then the sign-off. Each is
## measured on its own, at the worst case of the longest conclusion a chapter
## offers, because that is a run a player can actually have.
func _check_closing_run(a, box: Dictionary, ceremony_box: Dictionary) -> void:
	var paths: Array = _chapter_paths()
	if paths.is_empty():
		return
	for index in paths.size():
		var chapter: Dictionary = _load_json(String(paths[index]))
		var longest := ""
		for report in chapter.get("reports", []):
			var label := String((report as Dictionary).get("label", ""))
			if label.length() > longest.length():
				longest = label
		_check_ceremony(a, ceremony_box, String(chapter.get("id", "")), "filed conclusion card", longest)

	# The sign-off's ways out live in its key row (R3-02); its body is the
	# verdict's line, or the chapter's final line when no ending resolved -
	# the longer of the two, so that is what is measured.
	var last: Dictionary = _load_json(String(paths[paths.size() - 1]))
	var closing: Dictionary = last.get("chapter_end", {})
	_check_ceremony(a, ceremony_box, String(last.get("id", "")), "sign-off card",
		String(closing.get("final_line", "")))
	# The same card on a pad, which has no digits: it points at the title's
	# REPLAY entries in words.
	var main_script = load("res://scripts/app/main.gd")
	_check_ceremony(a, ceremony_box, String(last.get("id", "")), "sign-off card (pad)", "%s\n\n%s" % [
		String(closing.get("final_line", "")),
		String(main_script.PAD_REPLAY_PROMPT),
	])
	# The verdict's line at its longest: a run whose record broke at the
	# shift with the longest name (P7), on a pad, with the REPLAY words.
	var broke_last: Array = []
	for index in paths.size():
		broke_last.append({"is_canonical": index < paths.size() - 1})
	var verdict: String = main_script.closing_text(paths.size() - 1, paths.size(), broke_last)
	_check_ceremony(a, ceremony_box, String(last.get("id", "")), "sign-off card (verdict, pad)", "%s\n\n%s" % [
		verdict, String(main_script.PAD_REPLAY_PROMPT),
	])


## The end of the run is authored in its own file and shown in its own panel,
## so it needs the same arithmetic. An ending card that loses its last sentence
## loses the only payoff the game has.
func _check_endings(a, tree: SceneTree, ceremony_box: Dictionary) -> void:
	var data: Dictionary = _load_json("res://content/endings.json")
	if data.is_empty():
		a.is_true(false, "content/endings.json should load")
		return

	var scene := "res://scenes/ui/final_choice.tscn"
	var body_box := _measure_label(tree, scene, "Root/Body")
	var label_box := _measure_label(tree, scene, "Root/ChoiceLabel")
	var detail_box := _measure_label(tree, scene, "Root/ChoiceDetail")
	var note_box := _measure_label(tree, scene, "Root/LockedNote")

	var prompt: Dictionary = data.get("prompt", {})
	if body_box.has("font"):
		_check(a, body_box, "endings", "prompt body", String(prompt.get("body", "")))
	# The locked door's reason is drawn inside its card, under the label
	# (choice_canvas.gd): it has the card's inner width and NOTE_LINES lines.
	if note_box.has("font"):
		var canvas = load("res://scripts/ui/choice_canvas.gd")
		var card_box := note_box.duplicate()
		card_box["width"] = canvas.card_width(data.get("choices", []).size(), 640.0) - canvas.PAD * 2.0
		card_box["height"] = canvas.NOTE_LINES * canvas.LINE
		card_box["label"] = "the locked card's reason"
		_check(a, card_box, "endings", "locked note", String(prompt.get("locked_note", "")))
		# And every door's label in the card's LABEL_LINES.
		var label_card := card_box.duplicate()
		label_card["height"] = canvas.LABEL_LINES * canvas.LINE
		label_card["label"] = "a choice card's label"
		for entry in data.get("choices", []):
			_check(a, label_card, "endings", "card label %s" % String((entry as Dictionary).get("id", "")),
				String((entry as Dictionary).get("label", "")))
		# And its consequence one line of it (studio review, UI-01).
		var font: Font = card_box["font"]
		for entry in data.get("choices", []):
			var consequence := String((entry as Dictionary).get("consequence", ""))
			a.is_true(not consequence.is_empty(), "%s has a consequence line" % String((entry as Dictionary).get("id", "")))
			var width := font.get_string_size(consequence, HORIZONTAL_ALIGNMENT_LEFT, -1, int(card_box["font_size"])).x
			a.is_true(width <= float(card_box["width"]),
				"%s: its consequence needs %dpx of a %dpx card" % [String((entry as Dictionary).get("id", "")), int(width), int(card_box["width"])])

	for entry in data.get("choices", []):
		var choice: Dictionary = entry
		var id := String(choice.get("id", ""))
		if label_box.has("font"):
			_check(a, label_box, "endings", "choice label %s" % id, String(choice.get("label", "")))
		if detail_box.has("font"):
			_check(a, detail_box, "endings", "choice detail %s" % id, String(choice.get("detail", "")))

	var authored: Dictionary = data.get("endings", {})
	for ending_id in authored.keys():
		var cards: Array = (authored[ending_id] as Dictionary).get("cards", [])
		for index in cards.size():
			_check_ceremony(a, ceremony_box, "endings", "%s card %d" % [str(ending_id), index + 1],
				String(cards[index]))


## A dialogue line: laid out as the panel would lay it out at every text
## size - the column's width and the body's height from the panel's own
## fit, at the font size the panel sets for that step, in the room the
## body has under `speaker` (narrower beside a face). No slack here: the
## panel and this test measure with the same metrics, and the two texels a
## line was allowed past the body were its descenders, lost to the label's
## clip (R3-08's leftovers). And no line may run under the continue mark's
## ENTER cap.
func _check_dialogue(a, box: Dictionary, chapter_id: String, what: String, text: String,
		speaker: String) -> void:
	if text.is_empty():
		return
	var left: float = DialoguePanelScript.BODY_LEFT_PORTRAIT \
		if DialoguePanelScript.speaker_has_face(speaker) else DialoguePanelScript.BODY_LEFT_PLAIN
	var available: float = DialoguePanelScript.BODY_RIGHT - left
	for step in SettingsService.TEXT_SCALES:
		var scale := float(step)
		var size := roundi(AUTHORED_SIZE * scale)
		var laid: Dictionary = DialoguePanelScript.fit(box["font"], text, size, available, scale)
		var column := box.duplicate()
		column["font_size"] = size
		column["width"] = laid["width"]
		column["height"] = laid["body"]
		column["label"] = "%s at %d%%" % [String(box["label"]), roundi(scale * 100.0)]
		_check(a, column, chapter_id, what, text, 0.0)
		_check_clear_of_keys(a, box["font"], laid, chapter_id, "%s at %d%%" % [what, roundi(scale * 100.0)], text, size)


## No line of the body shares rows with the continue mark's keycap and runs
## under it (R3-08's leftovers, b): chapter 1's conclusion's seventh line at
## 100% dipped its descender three px into the ENTER cap. Measured on the
## panel's own layout - the lines as the engine breaks them, the cap's rows
## as KeyHintRow draws them, the body as the label clips it.
func _check_clear_of_keys(a, font: Font, laid: Dictionary, chapter_id: String, what: String,
		text: String, size: int) -> void:
	var line: float = DialoguePanelScript.line_height(font, size)
	var cap: Vector2 = DialoguePanelScript.cap_rows(font, size, float(laid["box"]))
	var keys_x: float = DialoguePanelScript.keys_left(font)
	var widths: PackedFloat32Array = DialoguePanelScript.line_widths(font, text, size, float(laid["width"]))
	var body_end: float = DialoguePanelScript.BODY_TOP + float(laid["body"])
	for index in widths.size():
		var top: float = DialoguePanelScript.BODY_TOP + index * line
		if top >= body_end:
			break
		var crosses := minf(top + line, body_end) > cap.x and top < cap.y
		var right: float = float(laid["left"]) + widths[index]
		a.is_true(not crosses or right <= keys_x,
			"%s: %s line %d runs under the ENTER keycap (it ends at %d, the cap starts at %d)" % [
				chapter_id, what, index + 1, int(right), int(keys_x)])


## A ceremony card: the same column at every text size.
func _check_ceremony(a, box: Dictionary, chapter_id: String, what: String, text: String) -> void:
	if text.is_empty():
		return
	for step in SettingsService.TEXT_SCALES:
		var scale := float(step)
		var column := box.duplicate()
		column["font_size"] = roundi(AUTHORED_SIZE * scale)
		column["label"] = "%s at %d%%" % [String(box["label"]), roundi(scale * 100.0)]
		_check(a, column, chapter_id, what, text)


func _check(a, box: Dictionary, chapter_id: String, what: String, text: String,
		tolerance: float = TOLERANCE_PX) -> void:
	if text.is_empty():
		return
	var font: Font = box["font"]
	var height: float = font.get_multiline_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, float(box["width"]), int(box["font_size"])
	).y
	a.is_true(
		height <= float(box["height"]) + tolerance,
		"%s: %s needs %dpx but %s gives %dpx - it will be cut off on screen" % [
			chapter_id, what, int(height), String(box["label"]), int(box["height"]),
		]
	)


## Every board entry's title fits its row beside its icon, in both panes:
## the evidence list and the case as built. The canvas clips rather than
## wraps, so an over-long title would lose its end without a sound.
func _check_board_rows(a, tree: SceneTree) -> void:
	var packed: PackedScene = load("res://scenes/ui/case_board.tscn")
	var board := packed.instantiate()
	tree.root.add_child(board)
	var canvas := board.get_node_or_null("BoardCanvas") as Control
	a.is_true(canvas != null, "The case board should have its canvas")
	if canvas != null:
		var font := canvas.get_theme_default_font()
		var script = load("res://scripts/ui/board_canvas.gd")
		var right: Rect2 = script.RIGHT_PANE
		var left: Rect2 = script.LEFT_PANE
		var list_width: float = right.size.x - 64.0 - script.ICON_STEP
		var case_width: float = left.size.x - script.VALUE_X - script.ICON_STEP - 8.0
		for chapter_path in _chapter_paths():
			var chapter: Dictionary = _load_json(String(chapter_path))
			for node in (chapter.get("board", {}) as Dictionary).get("nodes", []):
				var label := String((node as Dictionary).get("label", ""))
				var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				a.is_true(width <= list_width + TOLERANCE_PX,
					"'%s' needs %dpx on the evidence list, which gives %dpx" % [label, int(width), int(list_width)])
				a.is_true(width <= case_width + TOLERANCE_PX,
					"'%s' needs %dpx in the case pane, which gives %dpx" % [label, int(width), int(case_width)])
	tree.root.remove_child(board)
	board.free()


## The case board at every text size (R4: TEXT SIZE reaches the board and
## the report). Built as the fullest board each chapter can show - every
## piece collected, every node pinned to each slot that takes it, every link
## on the board - and measured on the frame the board lays itself out in
## (board_canvas.frame) at each step: every clue in the readout, the links on
## the board in it, the longest refusal; every tab, slot name, title, tag,
## link, prompt and FILE line on its row; the question on its line; the keys
## under it, on a keyboard and on a pad. The canvas clips a row rather than
## wraps it, and a Label stops drawing at its bottom edge, so a word too many
## is a word lost.
func _check_board_scales(a, tree: SceneTree, worst: Dictionary) -> void:
	for chapter_path in _chapter_paths():
		var chapter: Dictionary = _load_json(String(chapter_path))
		var id := String(chapter.get("id", ""))
		var board = _full_board(tree, chapter)
		var canvas = board.get_node("BoardCanvas")
		var readout_label := board.get_node("EvidenceText") as Label
		var font: Font = readout_label.get_theme_font("font")
		var wide: Font = ReportCanvas.wide_font(font)
		var spacing := float(readout_label.get_theme_constant("line_spacing"))
		var longest_slot := ""
		for slot_id in board.slot_order:
			if String(slot_id).length() > longest_slot.length():
				longest_slot = String(slot_id)
		var longest_title := ""
		for node_id in board.node_definitions:
			var title: String = canvas._title_of(String(node_id))
			if title.length() > longest_title.length():
				longest_title = title
		for step in SettingsService.TEXT_SCALES:
			var scale := float(step)
			var pct := "%d%%" % roundi(scale * 100.0)
			board.set_text_scale(scale)
			var size := BoardCanvas.font_size_for(scale)
			# A slot's tab: its readout holds every clue the chapter has, and
			# the longest refusal the board can word.
			_focus_tab(board, String(board.slot_order[0]))
			var f: Dictionary = board.board_frame()
			var readout: Rect2 = f["readout"]
			var where := "the board's readout at %s" % pct
			for clue in chapter.get("clues", []):
				_check_words(a, font, size, spacing, readout.size, id, "clue %s" % str((clue as Dictionary).get("id", "")),
					String((clue as Dictionary).get("body", "")), where)
			_check_words(a, font, size, spacing, readout.size, id, "the longest refusal",
				"%s does not take %s." % [longest_slot.to_upper(), longest_title], where)
			_check_board_rows_at(a, board, canvas, font, wide, f, id, pct, worst)
			# CONNECTIONS: every allowed link on the board, in the readout.
			_focus_tab(board, "relations")
			f = board.board_frame()
			readout = f["readout"]
			_check_words(a, font, size, spacing, readout.size, id, "every link on the board",
				board._placed_relations_text(), "the readout on CONNECTIONS at %s" % pct)
			_check_board_rows_at(a, board, canvas, font, wide, f, id, pct, worst)
			# FILE: the pane's lines, its keycap plate and the next step.
			_focus_tab(board, "report")
			_check_file_pane_at(a, board, font, board.board_frame(), id, pct, String(worst.get(id, {}).get("step", "")))
		board.set_text_scale(1.0)
		tree.root.remove_child(board)
		board.free()


## Every single line the board draws in frame `f` fits the room the canvas
## gives it: the question, the tabs, the prompts, THE CASE's names and
## entries, the evidence list's titles and tags, the links' lines, the panes'
## headers and quiet notes, and the hint row's keys.
func _check_board_rows_at(a, board, canvas, font: Font, wide: Font, f: Dictionary, id: String, pct: String,
		_worst: Dictionary) -> void:
	var size: int = f["size"]
	var title: Rect2 = f["title"]
	_check_line(a, font, size, String(board.central_question), title.size.x, id, "the question",
		"the board's question line at %s" % pct)
	# The tabs, at the full board's prices: inside the panes' span, and each
	# tab's name and price inside its frame.
	var entries: Array = canvas.tab_entries()
	var strip := BoardCanvas.tab_strip(font, entries, f)
	for index in strip.size():
		var tab: Dictionary = strip[index]
		var rect: Rect2 = tab["rect"]
		var price := String(entries[index][1])
		var end := float(tab["name_x"]) + _width(font, String(entries[index][0]), size) if price.is_empty() \
			else float(tab["price_x"]) + _width(font, price, size)
		a.is_true(end <= rect.end.x - 1.0 + TOLERANCE_PX,
			"%s: the %s tab's words end at %d, its frame at %d, at %s" % [id, String(entries[index][0]), int(end), int(rect.end.x), pct])
		a.is_true(rect.end.x <= BoardCanvas.SIDE + BoardCanvas.SPAN + TOLERANCE_PX,
			"%s: the %s tab ends at %d, past the panes' span (%d), at %s" % [
				id, String(entries[index][0]), int(rect.end.x), int(BoardCanvas.SIDE + BoardCanvas.SPAN), pct])
	for focus in board.focus_order:
		_check_line(a, font, size, canvas.prompt_text(String(focus)), BoardCanvas.SPAN, id,
			"the %s prompt" % String(focus), "the prompt line at %s" % pct)
	# THE CASE: each slot's name in its column, each entry beside or under it.
	var left: Rect2 = f["left"]
	var value_x: float = f["value_x"]
	var entry_x: float = value_x if canvas.case_side_by_side(font, f) else BoardCanvas.CASE_INDENT
	var names: Array = ["CONNECTIONS"]
	for slot_id in board.slot_order:
		names.append(String(slot_id).to_upper())
	for slot_name in names:
		_check_line(a, font, size, String(slot_name), value_x - 12.0, id, "slot name %s" % slot_name,
			"THE CASE's name column at %s" % pct)
	_check_line(a, font, size, "%d made" % board.relation_options.size(), left.size.x - value_x - 8.0, id,
		"the connections' count", "THE CASE's value column at %s" % pct)
	for node_id in board.node_definitions:
		_check_line(a, font, size, canvas._title_of(String(node_id)), left.size.x - entry_x - BoardCanvas.ICON_STEP - 8.0,
			id, "'%s' in THE CASE" % canvas._title_of(String(node_id)), "THE CASE at %s" % pct)
		# The evidence list, picked and pinned: the title on its row, the tag
		# beside it or on the row under it, clear of the icon.
		for pinned in [false, true]:
			var entry: Dictionary = canvas.evidence_entry(font, String(node_id), true, pinned, f)
			_check_entry(a, font, size, entry, id, "'%s'%s" % [canvas._title_of(String(node_id)), " pinned" if pinned else ""],
				"the evidence list at %s" % pct)
		# Pinned where its clue does not name the slot: the longer tag (R4-02).
		if not String((board.node_definitions[node_id] as Dictionary).get("evidence_id", "")).is_empty():
			var uncounted: Dictionary = canvas.evidence_entry(font, String(node_id), true, true, f, "no_such_slot")
			a.equals(String((uncounted["lines"] as Array).back()["text"]), BoardCanvas.UNCOUNTED,
				"%s: '%s' pinned where it does not count is tagged so" % [id, canvas._title_of(String(node_id))])
			_check_entry(a, font, size, uncounted, id, "'%s' pinned, not counted" % canvas._title_of(String(node_id)),
				"the evidence list at %s" % pct)
	for relation in board.relation_options:
		for made in [false, true]:
			var entry: Dictionary = canvas.relation_entry(font, relation, true, made, f)
			_check_entry(a, font, size, entry, id, "the link %s %s %s" % [
				relation.get("from", ""), relation.get("relation", ""), relation.get("to", "")],
				"the connections list at %s" % pct)
	var right: Rect2 = f["right"]
	for note in [BoardCanvas.NOTHING_YET, BoardCanvas.NO_LINKS_YET]:
		_check_line(a, font, size, note, right.size.x - 9.0 - 8.0, id, "'%s'" % note, "the offers pane at %s" % pct)
	for header in ["THE CASE", "EVIDENCE", "CONNECTIONS", "FILE THE REPORT"]:
		_check_line(a, wide, size, header, right.size.x - 9.0 - 8.0, id, "the %s header" % header, "a pane header at %s" % pct)
	# The keys under it all, as the board's hint row draws them, keyboard
	# and pad.
	var hint := (board.get_node("HintLabel") as Label).text
	var was_pad := InputGlyphs.pad
	for pad in [false, true]:
		InputGlyphs.pad = pad
		var keys_w := KeyHintRow.line_width(font, hint, size)
		a.is_true(keys_w <= (f["hint"] as Rect2).size.x + TOLERANCE_PX,
			"%s: the board's keys need %dpx (%s) but the hint row gives %dpx at %s" % [
				id, int(keys_w), "pad" if pad else "keyboard", int((f["hint"] as Rect2).size.x), pct])
	InputGlyphs.pad = was_pad


## A list entry's lines each in its room: a title or a link's line inside its
## clip; a tag right-aligned clear of the icon column.
func _check_entry(a, font: Font, size: int, entry: Dictionary, id: String, what: String, where: String) -> void:
	for item in entry["lines"]:
		var line: Dictionary = item
		var room: float = float(line["width"]) - (BoardCanvas.OFFER_X + BoardCanvas.ICON_STEP if bool(line["right"]) else 0.0)
		_check_line(a, font, size, String(line["text"]), room, id, "%s (row %d)" % [what, int(line["row"]) + 1], where)


## The FILE pane at a text size: each slot's name before the value column,
## its count after it, the keycap line in its plate on a keyboard and a pad,
## and the widest next step the chapter can name.
func _check_file_pane_at(a, board, font: Font, f: Dictionary, id: String, pct: String, step_words: String) -> void:
	var size: int = f["size"]
	var pane: Rect2 = f["right"]
	var value_x: float = f["value_x"]
	var where := "the FILE pane at %s" % pct
	for slot_id in board.slot_order:
		_check_line(a, font, size, String(slot_id).to_upper(), value_x - 9.0 - 6.0, id, "slot name %s" % slot_id, where)
		var minimum := int(board.slot_minimums.get(slot_id, 0))
		_check_line(a, font, size, BoardCanvas.file_count_text(9, minimum), pane.size.x - value_x - 8.0, id,
			"the %s count" % slot_id, where)
	var y: float = BoardCanvas.first_row_y(pane, f) + float(board.slot_order.size()) * float(f["row"]) \
		+ roundf(6.0 * float(f["scale"]))
	var box := BoardCanvas.file_box(y, f)
	var was_pad := InputGlyphs.pad
	for pad in [false, true]:
		InputGlyphs.pad = pad
		for keys in [BoardCanvas.FILE_OPEN, BoardCanvas.FILE_REVIEW]:
			var width := KeyHintRow.line_width(font, keys, size)
			a.is_true(width <= box.size.x - 4.0 + TOLERANCE_PX,
				"%s: '%s' needs %dpx (%s) of a %dpx plate in %s" % [id, keys, int(width), "pad" if pad else "keyboard", int(box.size.x), where])
	InputGlyphs.pad = was_pad
	if not step_words.is_empty():
		_check_line(a, font, size, "next: %s" % step_words, pane.size.x - 18.0, id, "the widest next step", where)


## The report at every text size, measured on report_canvas.layout: each
## conclusion's card in the stack's room with the worst warning the chapter
## can put up under it (second zero's readiness, every clue unread), the
## warning's lines in its box, the words clear of the FILED stamp, the
## header's count beside its keys, the bar's every line on its plate.
func _check_report_scales(a, tree: SceneTree, worst: Dictionary) -> void:
	for chapter_path in _chapter_paths():
		var chapter: Dictionary = _load_json(String(chapter_path))
		var id := String(chapter.get("id", ""))
		var panel = (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
		tree.root.add_child(panel)
		panel.configure(chapter.get("reports", []), chapter.get("clues", []))
		panel.set_question(String(chapter.get("central_question", "")))
		var warning_label := panel.get_node("ReviewWarning") as Label
		var font: Font = warning_label.get_theme_font("font")
		var wide: Font = ReportCanvas.wide_font(font)
		var spacing := float(warning_label.get_theme_constant("line_spacing"))
		var labels: Array = []
		for report in chapter.get("reports", []):
			labels.append(String((report as Dictionary).get("label", "")))
		var unread: Array[String] = []
		for clue in chapter.get("clues", []):
			if bool((clue as Dictionary).get("valid_for_report", true)):
				unread.append(String((clue as Dictionary).get("title", (clue as Dictionary).get("id", ""))))
		var warnings: Array = (worst.get(id, {}) as Dictionary).get("warnings", []).duplicate()
		warnings.append("NOT YET READ: %s. You can still submit." % ", ".join(unread))
		for step in SettingsService.TEXT_SCALES:
			var scale := float(step)
			var pct := "%d%%" % roundi(scale * 100.0)
			var size := roundi(12.0 * scale)
			for warning in warnings:
				var warned := ReportCanvas.layout(font, wide, scale, String(panel.central_question), labels,
					String(warning), spacing)
				var box: Rect2 = warned["warning"]
				_check_words(a, font, size, spacing, box.size, id, "a warning", String(warning), "the report's warning box at %s" % pct)
				var room := float(warned["cards_bottom"]) - float(warned["cards_top"])
				for index in labels.size():
					a.is_true(float(warned["heights"][index]) <= room + TOLERANCE_PX,
						"%s: conclusion %d's card needs %dpx but the stack has %dpx over the warning at %s" % [
							id, index + 1, int(warned["heights"][index]), int(room), pct])
			var l := ReportCanvas.layout(font, wide, scale, String(panel.central_question), labels, "", spacing)
			var body_room := Vector2(float(l["measure"]), 0.0)
			for index in labels.size():
				body_room.y = float(l["heights"][index]) - roundf(ReportCanvas.CARD_PAD_TOP * scale) - roundf(ReportCanvas.CARD_PAD_BOTTOM * scale)
				_check(a, {"font": font, "font_size": size, "width": body_room.x, "height": body_room.y,
					"label": "its card at %s" % pct}, id, "conclusion %d" % (index + 1), String(labels[index]))
			a.is_true(float(l["text_x"]) + float(l["measure"]) < float(l["stamp_x"]),
				"%s: the cards' words wrap short of the FILED stamp at %s" % [id, pct])
			_check_line(a, wide, size, ReportCanvas.FILED, float(l["stamp_w"]) - 2.0 * float(l["stamp_pad"]), id, "FILED",
				"the stamp at %s" % pct)
			if int(l["question_lines"]) > 1:
				a.is_true(false, "%s: the question takes %d lines at %s - the header was laid out for one" % [
					id, int(l["question_lines"]), pct])
			# The header: FILE ONE CONCLUSION, then the count, then the keys.
			var keys: Rect2 = l["keys"]
			var head_end := ReportCanvas.CARD_X + _width(font, "FILE ONE CONCLUSION", size) + roundf(14.0 * scale)
			for where in [ReportCanvas.where_text(-1, labels.size()), ReportCanvas.where_text(labels.size() - 1, labels.size())]:
				var where_x := keys.position.x - roundf(14.0 * scale) - _width(font, where, size)
				a.is_true(head_end <= where_x + TOLERANCE_PX,
					"%s: the header's '%s' starts at %d, over FILE ONE CONCLUSION (to %d), at %s" % [id, where, int(where_x), int(head_end), pct])
			# The bar: each of its lines on its plate, keyboard and pad.
			var bar: Rect2 = l["submit"]
			var was_pad := InputGlyphs.pad
			for pad in [false, true]:
				InputGlyphs.pad = pad
				for text in [panel.SUBMIT_TEXT, panel.ARMED_TEXT, panel.CHOOSE_TEXT, panel.NOT_READY_TEXT, panel.FILED_TEXT]:
					var width := KeyHintRow.line_width(font, String(text), size)
					a.is_true(width <= bar.size.x - 16.0 + TOLERANCE_PX,
						"%s: '%s' needs %dpx (%s) of the %dpx bar at %s" % [id, text, int(width), "pad" if pad else "keyboard", int(bar.size.x), pct])
			InputGlyphs.pad = was_pad
			a.is_true(KeyHintRow.cap_height(size) + UiDraw.LIP + 2.0 <= bar.size.y,
				"%s: the bar holds its keycap and lip at %s" % [id, pct])
		tree.root.remove_child(panel)
		panel.free()


## A Label's words in its box: every line a font height, the Label's line
## spacing between them (what EvidenceText and ReviewWarning draw), against
## the box's height - in _check's style, with its tolerance.
func _check_words(a, font: Font, size: int, spacing: float, box: Vector2, chapter_id: String, what: String,
		text: String, where: String) -> void:
	if text.is_empty():
		return
	var line := font.get_height(size)
	var lines := int(roundf(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.x, size).y / line))
	var needed := lines * line + maxf(0.0, lines - 1) * spacing
	a.is_true(needed <= box.y + TOLERANCE_PX,
		"%s: %s needs %dpx (%d lines) but %s gives %dpx - it will be cut off on screen" % [
			chapter_id, what, int(needed), lines, where, int(box.y)])


## A single drawn line in the room it is clipped to.
func _check_line(a, font: Font, size: int, text: String, room: float, chapter_id: String, what: String,
		where: String) -> void:
	if text.is_empty():
		return
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	a.is_true(width <= room + TOLERANCE_PX,
		"%s: %s needs %dpx but %s gives %dpx - it will be clipped" % [chapter_id, what, int(width), where, int(room)])


func _width(font: Font, text: String, size: int) -> float:
	return ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)


## A board with everything a chapter can put on it: every piece collected,
## every node pinned to each slot that takes it, every allowed link made.
## The harness has no live tree, so the canvas is told its panel.
func _full_board(tree: SceneTree, chapter: Dictionary):
	var board = (load("res://scenes/ui/case_board.tscn") as PackedScene).instantiate()
	tree.root.add_child(board)
	board.get_node("BoardCanvas").panel = board
	var schema: Dictionary = chapter.get("board", {})
	var model := CaseBoardState.new()
	model.configure(schema)
	var registry := EvidenceRegistry.new()
	registry.configure(chapter.get("clues", []))
	var ids: Array = []
	for clue in chapter.get("clues", []):
		ids.append(String((clue as Dictionary).get("id", "")))
	registry.apply_committed_event({"action_count": 1, "grant_clues": ids})
	for slot in schema.get("slots", []):
		for node in schema.get("nodes", []):
			model.place_node(String((slot as Dictionary).get("id", "")), String((node as Dictionary).get("id", "")))
	for relation in schema.get("allowed_relations", []):
		model.add_relation(String(relation.get("from", "")), String(relation.get("relation", "")), String(relation.get("to", "")))
	board.configure(model, schema, registry, chapter.get("clues", []))
	board.set_question(String(chapter.get("central_question", "")))
	return board


func _focus_tab(board, tab: String) -> void:
	board.focus_index = maxi(0, board.focus_order.find(tab))
	board.option_index = 0
	board._refresh()


func _measure_label(tree: SceneTree, scene_path: String, label_name: String) -> Dictionary:
	var packed: PackedScene = load(scene_path)
	if packed == null:
		return {}
	var panel := packed.instantiate()
	tree.root.add_child(panel)
	var node := panel.get_node_or_null(label_name)
	var box: Dictionary = {}
	if node is Control:
		var control := node as Control
		var font: Font = null
		var font_size := 0
		if control is RichTextLabel:
			font = control.get_theme_font("normal_font")
			font_size = control.get_theme_font_size("normal_font_size")
		else:
			font = control.get_theme_font("font")
			font_size = control.get_theme_font_size("font_size")
		if font != null:
			box = {
				"font": font,
				"font_size": font_size,
				"width": control.size.x,
				"height": control.size.y,
				"label": "%s/%s" % [scene_path.get_file(), label_name],
			}
	tree.root.remove_child(panel)
	panel.free()
	return box


func _chapter_paths() -> Array:
	var listed: Dictionary = _load_json(CHAPTER_LIST_PATH)
	return listed.get("chapters", [])


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	# The story text in the language being measured (English needs nothing).
	if path.begins_with(ContentLoader.CONTENT_ROOT) and path != CHAPTER_LIST_PATH:
		ContentLoader.localise(parsed, path, _locale)
	return parsed
