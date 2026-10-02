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

## The header the report panel prints above the selected conclusion.
const REPORT_HEADER := "CONCLUSION 1 OF 2  (LEFT / RIGHT to change)"

# A little slack, because font metrics and the engine's own line breaking can
# disagree by a pixel or two. Not enough to hide a lost line.
const TOLERANCE_PX := 2.0

## The dialogue box and the ceremony column scale with the TEXT SIZE setting
## (R3-09): every line is measured at each step, at the size the panel would
## set - 12 px at 100%, and roundi(12 * scale) past it.
const AUTHORED_SIZE := 12.0


func run(a) -> void:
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
		_check_dialogue(a, dialogue_box, id, "briefing", "%s\n\n%s" % [
			String(briefing.get("text", "")), String(briefing.get("time_rule", "")),
		], String(briefing.get("speaker", "")))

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
		_check_readiness(a, tree, warning_box)


const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


## The report's warning box holds why a conclusion is not ready (R3-01), and
## the worst case is second zero: the shift not begun, every clue uncollected,
## every slot short - three lines. Each chapter's, for each of its conclusions,
## with the chain line at the longest step the chapter can name, has to fit.
## Built through Main, since the lines are Main's (report_readiness).
func _check_readiness(a, tree: SceneTree, box: Dictionary) -> void:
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
		for entry in main.content.get("interactions", []):
			var words: String = main._step_words(entry)
			if words.length() > longest_step.length():
				longest_step = words
		for report in main.content.get("reports", []):
			var report_id := String((report as Dictionary).get("id", ""))
			var state: Dictionary = main.report_readiness(report_id)
			a.equals(state.get("ok", true), false, "%s: %s is not ready at second zero" % [id, report_id])
			var lines: Array = (state.get("lines", []) as Array).duplicate()
			if not lines.is_empty() and String(lines[0]).begins_with("The shift is not done"):
				lines[0] = main.CHAIN_LINE % longest_step
			a.is_true(lines.size() <= 3, "%s: %s's readiness is at most three lines (%d)" % [id, report_id, lines.size()])
			_check(a, box, id, "readiness for %s" % report_id, "\n".join(PackedStringArray(lines)))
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
	return parsed
