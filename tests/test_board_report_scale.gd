extends RefCounted

## The case board and the report at every TEXT SIZE.
##
## R3-09 took the setting to the HUD and the dialogue and recorded the rest as
## a known gap: the board and the report kept their authored 12 px, though the
## store page promises three text sizes. Both now lay themselves out at the
## words' size (board_canvas.frame, report_canvas.layout) and Main hands them
## the setting.
##
## At 100% every rect is the one it always was: pinned here as numbers taken
## from the formulas as they stood before the change (and a 100% capture of
## both panels came out pixel-identical to one taken before it). At 125% and
## 150% each frame is checked for order - nothing stands over anything, each
## pane keeps its rows, the cards keep their room over the warning and the
## bar. Whether the words fit their boxes is test_text_fits_panels' (every
## clue, conclusion, warning and tab, at every step).

const SettingsService := preload("res://scripts/app/settings_service.gd")
const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
const ReportCanvas := preload("res://scripts/ui/report_canvas.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]

## Each chapter's tabs at second zero (every slot 0 of its minimum, no
## connections), at 100%, as board_canvas._draw_tabs placed them.
const TABS_TODAY := {
	"cargo_seal_breach": [
		Rect2(12, 26, 64, 15), Rect2(81, 26, 84, 15), Rect2(170, 26, 68, 15), Rect2(243, 26, 90, 15),
		Rect2(338, 26, 36, 15),
	],
	"hydroponics_second_growth": [
		Rect2(12, 26, 76, 15), Rect2(93, 26, 88, 15), Rect2(186, 26, 68, 15), Rect2(259, 26, 90, 15),
		Rect2(354, 26, 36, 15),
	],
	"genetics_common_stock": [
		Rect2(12, 26, 66, 15), Rect2(83, 26, 86, 15), Rect2(174, 26, 88, 15), Rect2(267, 26, 68, 15),
		Rect2(340, 26, 90, 15), Rect2(435, 26, 36, 15),
	],
}
## Each chapter's conclusion cards with nothing chosen, and the FILED stamp
## on the first, at 100%, as report_canvas drew them. A card is as tall as
## its words, so these follow the content: the R4 story pass reordered the
## conclusions (the true one is no longer first) and rewrote their labels,
## and R4-35 gave shift two a third.
const CARDS_TODAY := {
	"cargo_seal_breach": [Rect2(16, 56, 608, 42), Rect2(16, 106, 608, 42), Rect2(16, 156, 608, 42)],
	"hydroponics_second_growth": [Rect2(16, 56, 608, 42), Rect2(16, 106, 608, 42), Rect2(16, 156, 608, 42)],
	"genetics_common_stock": [Rect2(16, 56, 608, 42), Rect2(16, 106, 608, 42), Rect2(16, 156, 608, 42)],
}
const STAMP_TODAY := {
	"cargo_seal_breach": Rect2(564, 68, 48, 18),
	"hydroponics_second_growth": Rect2(564, 68, 48, 18),
	"genetics_common_stock": Rect2(564, 68, 48, 18),
}
## The board's labels and the report's bar and warning box, as the scenes
## author them.
const BOARD_LABELS_TODAY := {
	"Title": Rect2(16, 6, 608, 23), "EvidenceText": Rect2(120, 208, 400, 125),
	"HintLabel": Rect2(16, 335, 608, 23),
}
const REPORT_LABELS_TODAY := {
	"ReviewWarning": Rect2(16, 230, 608, 66), "Submit": Rect2(16, 306, 608, 28),
}
## The report header's keys and the board's hint row at 12 px, in canvas px.
const CHOOSE_KEYS_W_TODAY := 126.0
const BOARD_HINT_W_TODAY := 383.0
const BOARD_HINT := "LEFT/RIGHT tab · UP/DOWN evidence · ENTER pin or unpin · ESC close · ~time holds here"


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree")
	if tree == null:
		return
	var probe := Label.new()
	tree.root.add_child(probe)
	var font: Font = probe.get_theme_font("font")
	tree.root.remove_child(probe)
	probe.free()
	_test_keycaps_scale(a, font)
	_test_frame_at_100(a, font)
	_test_lists_scroll(a)
	for path in _chapter_paths():
		var chapter: Dictionary = _load_json(String(path))
		_test_board(a, tree, chapter)
		_test_report(a, tree, chapter)
	_test_main_hands_on_the_setting(a, tree)


## The keycap row grows with its words (UiDraw.draw_keycap takes the size):
## a cap as tall as the words, its gaps and minimum width scaled, a drawn
## arrow with more rows - and at 12 px every one of them what it was.
func _test_keycaps_scale(a, font: Font) -> void:
	a.equals(KeyHintRow.cap_height(12), 12.0, "At 12 px a keycap is 12 tall, as it was")
	a.equals(KeyHintRow.cap_height(15), 15.0, "At 15 px it is 15")
	a.equals(KeyHintRow.cap_height(18), 18.0, "At 18 px it is 18")
	a.equals(KeyHintRow.words_baseline(100.0, 12), 110.0, "At 12 px the words sit 10 under the cap's top, as they did")
	a.equals(UiDraw.arrow_steps(12), 3, "At 12 px a drawn arrow has its three rows")
	a.equals(UiDraw.arrow_steps(18), 5, "At 18 px it has five")
	a.equals(ceilf(KeyHintRow.line_width(font, ReportCanvas.CHOOSE, 12)), CHOOSE_KEYS_W_TODAY,
		"The report header's keys measure what they did at 12 px")
	a.equals(KeyHintRow.line_width(font, BOARD_HINT, 12), BOARD_HINT_W_TODAY,
		"The board's hint row measures what it did at 12 px")
	var at_18 := KeyHintRow.line_width(font, BOARD_HINT, 18)
	a.is_true(at_18 >= BOARD_HINT_W_TODAY * 1.45,
		"At 18 px the hint row grows with its words, caps and gaps (%d against %d)" % [int(at_18), int(BOARD_HINT_W_TODAY)])


## board_canvas.frame at 100% is exactly the board's authored constants,
## whatever the readout would need.
func _test_frame_at_100(a, font: Font) -> void:
	for need in [0.0, 400.0]:
		var f := BoardCanvas.frame(font, 1.0, need)
		a.equals(f["size"], 12, "At 100% the board's words are 12 px")
		a.equals(f["title"], Rect2(16, 6, 608, 23), "At 100% the question's line is where it was")
		a.equals([f["tabs_y"], f["tab_h"], f["prompt_y"]], [26.0, 15.0, 53.0],
			"At 100% the tabs and the prompt are where they were")
		a.equals(f["left"], Rect2(12, 62, 300, 138), "At 100% THE CASE is the pane it was")
		a.equals(f["right"], Rect2(320, 62, 308, 138), "At 100% the offers pane is the pane it was")
		a.equals([f["row"], f["header"], f["value_x"], f["lift"]], [13.0, 17.0, 86.0, 10.0],
			"At 100% the rows, headers and the value column are what they were")
		a.equals(f["readout"], Rect2(120, 208, 400, 125), "At 100%% the readout keeps its 125-px box (asked for %d)" % int(need))
		a.equals(f["rule_y"], 204.0, "At 100% the rule is at 204")
		a.equals(f["hint"], Rect2(16, 335, 608, 23), "At 100% the hint row is where it was")
		a.equals(BoardCanvas.first_row_y(f["right"], f), 90.0, "At 100% a pane's first row stands at 90")


## The lists keep their focused entry in view with the same centred window
## they always drew, for entries of one height; the report's stack shows the
## top while the focused card fits under it.
func _test_lists_scroll(a) -> void:
	var mismatches := 0
	for count in range(1, 10):
		for fits in range(1, 11):
			for pick in count:
				var heights: Array = []
				for _i in count:
					heights.append(13.0)
				var got := BoardCanvas.list_window(heights, pick, fits * 13.0 + 7.0)
				var first := clampi(pick - fits / 2, 0, maxi(0, count - fits))
				if got != Vector2i(first, mini(count, first + fits)):
					mismatches += 1
	a.equals(mismatches, 0, "list_window is the lists' old centred window for rows of one height")
	var mixed := BoardCanvas.list_window([13.0, 26.0, 13.0, 26.0, 13.0], 3, 52.0)
	a.is_true(mixed.x <= 3 and mixed.y > 3, "A list of two heights keeps its pick in view (%s)" % str(mixed))
	a.equals(ReportCanvas.card_window([54.0, 42.0, 42.0], -1, 166.0, 8.0), Vector2i(0, 3),
		"Cards that fit together all show")
	a.equals(ReportCanvas.card_window([100.0, 82.0], -1, 171.0, 12.0), Vector2i(0, 1),
		"With nothing chosen the stack starts at the top")
	a.equals(ReportCanvas.card_window([100.0, 82.0], 1, 171.0, 12.0), Vector2i(1, 2),
		"The focused card is shown when it does not fit under the one before")
	a.equals(ReportCanvas.card_window([82.0, 82.0, 82.0], 2, 180.0, 12.0), Vector2i(1, 3),
		"...starting as near the top as lets it")


## One chapter's board: its tabs and labels at 100% as they were; at 125% and
## 150% every region in order on every tab, with every piece collected, every
## node pinned where it goes and every link on the board - the fullest board
## the chapter can show.
func _test_board(a, tree: SceneTree, chapter: Dictionary) -> void:
	var id := String(chapter.get("id", ""))
	var board = _board(tree, chapter, false)
	var canvas = board.get_node("BoardCanvas")
	var font: Font = canvas.get_theme_default_font()
	board.set_text_scale(1.0)
	var strip := BoardCanvas.tab_strip(font, canvas.tab_entries(), board.board_frame())
	var rects: Array = []
	for tab in strip:
		rects.append((tab as Dictionary)["rect"])
	a.equals(rects, TABS_TODAY.get(id, []), "%s: at 100%% the tabs are the ones they were" % id)
	_check_labels(a, board, BOARD_LABELS_TODAY, 12, "%s: at 100%%" % id)
	_free(tree, board)

	board = _board(tree, chapter, true)
	canvas = board.get_node("BoardCanvas")
	for step in [1.25, 1.5]:
		var scale := float(step)
		var at := "%s at %d%%" % [id, roundi(scale * 100.0)]
		board.set_text_scale(scale)
		var size := roundi(12.0 * scale)
		for focus in board.focus_order:
			board.focus_index = board.focus_order.find(focus)
			board.option_index = 0
			board._refresh()
			var f: Dictionary = board.board_frame()
			_check_frame_order(a, font, f, "%s, %s" % [at, focus])
			strip = BoardCanvas.tab_strip(font, canvas.tab_entries(), f)
			var last: Rect2 = (strip[strip.size() - 1] as Dictionary)["rect"]
			a.is_true(last.end.x <= BoardCanvas.SIDE + BoardCanvas.SPAN,
				"%s: the tabs end at %d, inside the panes' span" % [at, int(last.end.x)])
			var readout: Rect2 = f["readout"]
			var placed := {"Title": f["title"], "HintLabel": f["hint"]}
			if readout.size.y > 0.0:
				placed["EvidenceText"] = readout
			_check_labels(a, board, placed, size, "%s, %s:" % [at, focus])
			a.equals((board.get_node("EvidenceText") as Label).visible, readout.size.y > 0.0,
				"%s, %s: the readout shows where it has room" % [at, focus])
			if focus == "report":
				a.equals(f["rule_y"], -1.0, "%s: on FILE the readout gives its room to the panes" % at)
				a.equals((f["right"] as Rect2).end.y, (f["hint"] as Rect2).position.y - 4.0,
					"%s: ...which reach down to the hint row" % at)
				_check_file_pane(a, font, board, f, at)
			else:
				a.is_true(readout.size.y >= float(f["line"]),
					"%s, %s: the readout keeps at least a line (%d)" % [at, focus, int(readout.size.y)])
				a.is_true(board.readout_need() <= readout.size.y + 0.01,
					"%s, %s: the readout holds what the tab can show (%d of %d)" % [
						at, focus, int(board.readout_need()), int(readout.size.y)])
	board.set_text_scale(1.0)
	_check_labels(a, board, BOARD_LABELS_TODAY, 12, "%s: back at 100%%" % id)
	_free(tree, board)


## Top to bottom, nothing over anything: the question's words, the tabs, the
## prompt's words, the panes (each with MIN_ROWS rows), the rule, the
## readout, the hint row and its keycaps.
func _check_frame_order(a, font: Font, f: Dictionary, at: String) -> void:
	var size: int = f["size"]
	var line: float = f["line"]
	var ascent: float = f["ascent"]
	var descent := ceilf(font.get_descent(size))
	var tabs_y: float = f["tabs_y"]
	var tab_h: float = f["tab_h"]
	var prompt_y: float = f["prompt_y"]
	var left: Rect2 = f["left"]
	var right: Rect2 = f["right"]
	var hint: Rect2 = f["hint"]
	var readout: Rect2 = f["readout"]
	a.equals(size, roundi(BoardCanvas.AUTHORED_SIZE * float(f["scale"])), "%s: the words wear the step's size" % at)
	a.is_true((f["title"] as Rect2).position.y + line < tabs_y, "%s: the question's words end over the tabs" % at)
	a.is_true(tab_h >= line + 2.0, "%s: a tab is taller than its words (%d for %d)" % [at, int(tab_h), int(line)])
	a.is_true(tabs_y + tab_h < prompt_y - ascent, "%s: the prompt's words start under the tabs" % at)
	a.is_true(prompt_y + descent < left.position.y, "%s: the panes start under the prompt" % at)
	a.equals(left.position.y, right.position.y, "%s: the panes stand level" % at)
	a.equals(left.size.y, right.size.y, "%s: ...and as tall" % at)
	var rows := floorf((right.end.y - (BoardCanvas.first_row_y(right, f) - float(f["lift"]))) / float(f["row"]))
	a.is_true(rows >= BoardCanvas.MIN_ROWS, "%s: each pane keeps %d rows (%d)" % [at, BoardCanvas.MIN_ROWS, int(rows)])
	if float(f["rule_y"]) >= 0.0:
		a.is_true(left.end.y < float(f["rule_y"]) and float(f["rule_y"]) < readout.position.y,
			"%s: the rule stands between the panes and the readout" % at)
	a.is_true(readout.end.y <= hint.position.y, "%s: the readout ends over the hint row" % at)
	a.is_true(readout.position.x >= BoardCanvas.SIDE and readout.end.x <= BoardCanvas.SIDE + BoardCanvas.SPAN,
		"%s: the readout stands inside the panes' span" % at)
	var cap := KeyHintRow.cap_height(size)
	var cap_top := floorf(hint.position.y + (hint.size.y - cap) / 2.0)
	a.is_true(cap_top >= hint.position.y and cap_top + cap + UiDraw.LIP <= hint.end.y,
		"%s: the hint row's keycaps, lip and all, stand inside it" % at)
	a.is_true(hint.end.y <= 358.0, "%s: the hint row ends inside the plate's frame" % at)


## The FILE pane at a larger size: its slot lines, the keycap plate and the
## next step all inside the pane.
func _check_file_pane(a, font: Font, board, f: Dictionary, at: String) -> void:
	var pane: Rect2 = f["right"]
	var y: float = BoardCanvas.first_row_y(pane, f) + float(board.slot_order.size()) * float(f["row"])
	y += roundf(6.0 * float(f["scale"]))
	var box := BoardCanvas.file_box(y, f)
	var cap := KeyHintRow.cap_height(int(f["size"]))
	a.is_true(box.size.y >= cap + UiDraw.LIP + 2.0, "%s: the FILE plate holds its keycap and lip" % at)
	var step_bottom := box.end.y + 6.0 + float(f["line"])
	a.is_true(step_bottom <= pane.end.y, "%s: the FILE pane holds its slots, plate and next step (%d of %d)" % [
		at, int(step_bottom), int(pane.end.y)])


## One chapter's report: its cards, stamp, bar and warning box at 100% as
## they were; at 125% and 150%, with the warning at its worst (every clue
## unread, the note offering to submit), the header, the cards, the warning
## and the bar in order, and the focused card always shown whole.
func _test_report(a, tree: SceneTree, chapter: Dictionary) -> void:
	var id := String(chapter.get("id", ""))
	var panel = _report(tree, chapter)
	panel.set_text_scale(1.0)
	var l: Dictionary = panel.report_layout()
	a.equals([l["question_y"], l["header_y"], l["cards_top"]], [26.0, 48.0, 56.0],
		"%s: at 100%% the question, the header and the first card are where they were" % id)
	a.equals(l["keys"], Rect2(624.0 - CHOOSE_KEYS_W_TODAY, 37, CHOOSE_KEYS_W_TODAY, 14),
		"%s: at 100%% the header's keys are where they were" % id)
	var cards: Array = []
	for entry in ReportCanvas.card_rects(l, -1):
		cards.append(entry[1])
	a.equals(cards, CARDS_TODAY.get(id, []), "%s: at 100%% the cards are the ones they were" % id)
	if not cards.is_empty():
		a.equals(ReportCanvas.stamp_rect(l, cards[0]), STAMP_TODAY.get(id, Rect2()),
			"%s: at 100%% the FILED stamp is where it was" % id)
	a.equals([l["warning"], l["submit"]], [REPORT_LABELS_TODAY["ReviewWarning"], REPORT_LABELS_TODAY["Submit"]],
		"%s: at 100%% the warning box and the bar are where they were" % id)
	_check_labels(a, panel, REPORT_LABELS_TODAY, 12, "%s: at 100%%" % id)

	var clue_ids: Array = []
	for clue in chapter.get("clues", []):
		clue_ids.append(String((clue as Dictionary).get("id", "")))
	panel.show_review_warning(clue_ids)
	for step in [1.25, 1.5]:
		var scale := float(step)
		panel.set_text_scale(scale)
		for pick in range(-1, panel.hypotheses.size()):
			panel.selected_index = pick
			panel._refresh()
			var at := "%s at %d%%, %s" % [id, roundi(scale * 100.0),
				"nothing chosen" if pick < 0 else "card %d" % (pick + 1)]
			l = panel.report_layout()
			_check_report_order(a, l, panel, pick, at)
	panel.set_text_scale(1.0)
	_check_labels(a, panel, REPORT_LABELS_TODAY, 12, "%s: back at 100%%" % id)
	_free(tree, panel)


func _check_report_order(a, l: Dictionary, panel, pick: int, at: String) -> void:
	var keys: Rect2 = l["keys"]
	var warning: Rect2 = l["warning"]
	var submit: Rect2 = l["submit"]
	var top: float = l["cards_top"]
	var bottom: float = l["cards_bottom"]
	a.equals(l["size"], roundi(12.0 * float(l["scale"])), "%s: the words wear the step's size" % at)
	a.is_true(keys.position.x >= ReportCanvas.CARD_X and keys.end.x <= ReportCanvas.CARD_X + ReportCanvas.CARD_W,
		"%s: the header's keys stand inside the column" % at)
	a.is_true(keys.end.y + UiDraw.LIP <= top, "%s: the first card starts under the header's keycaps" % at)
	a.is_true(warning.size.y > 0.0 and warning.end.y < submit.position.y,
		"%s: the warning box stands over the bar" % at)
	a.is_true(bottom < warning.position.y, "%s: the cards end over the warning box" % at)
	a.equals(submit.end.y, 334.0, "%s: the bar keeps its bottom edge" % at)
	_check_labels(a, panel, {"ReviewWarning": warning, "Submit": submit}, int(l["size"]), "%s:" % at)
	var shown := ReportCanvas.card_rects(l, pick)
	a.is_true(not shown.is_empty(), "%s: the stack shows a card" % at)
	var focused := false
	for entry in shown:
		var rect: Rect2 = entry[1]
		focused = focused or int(entry[0]) == maxi(pick, 0)
		a.is_true(rect.position.y >= top and rect.end.y <= bottom + 0.01,
			"%s: card %d stands whole in the stack's room (%d..%d in %d..%d)" % [
				at, int(entry[0]) + 1, int(rect.position.y), int(rect.end.y), int(top), int(bottom)])
		var stamp := ReportCanvas.stamp_rect(l, rect)
		a.is_true(rect.encloses(stamp), "%s: the FILED stamp stands inside its card" % at)
		a.is_true(rect.position.x + float(l["text_x"]) + float(l["measure"]) < stamp.position.x,
			"%s: the words wrap short of the stamp" % at)
	a.is_true(focused, "%s: the focused card is among those shown" % at)


## The labels a panel places stand at `rects` and wear `size`.
func _check_labels(a, panel, rects: Dictionary, size: int, at: String) -> void:
	for label_name in rects:
		var label := panel.get_node_or_null(String(label_name)) as Label
		a.is_true(label != null, "%s %s exists" % [at, label_name])
		if label == null:
			continue
		a.equals(Rect2(label.position, label.size), rects[label_name], "%s %s stands at its rect" % [at, label_name])
		a.equals(label.get_theme_font_size("font_size"), size, "%s %s wears %d px" % [at, label_name, size])


## Main hands the setting to the board and the report as to the HUD and the
## dialogue (main._apply_text_scale).
func _test_main_hands_on_the_setting(a, tree: SceneTree) -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test("user://saves_test_board_scale_%d" % Time.get_ticks_usec())
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main.settings.set_text_scale(1.5)
	main._apply_text_scale()
	a.equals(main.board_ui.text_scale, 1.5, "Main hands 150% to the case board")
	a.equals(main.report_ui.text_scale, 1.5, "...and to the report")
	a.equals((main.board_ui.get_node("EvidenceText") as Label).get_theme_font_size("font_size"), 18,
		"The board's readout wears 18 px at 150%")
	a.equals((main.report_ui.get_node("Submit") as Label).get_theme_font_size("font_size"), 18,
		"The report's bar wears 18 px at 150%")
	main.settings.set_text_scale(1.0)
	main._apply_text_scale()
	a.equals(main.board_ui.text_scale, 1.0, "...and 100% back")
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	tree.root.remove_child(main)
	main.free()


## A case board configured with a chapter: at second zero, or with every
## piece collected, every node pinned to each slot that takes it and every
## allowed link on the board. The harness has no live tree, so the canvas
## is told its panel.
func _board(tree: SceneTree, chapter: Dictionary, full: bool):
	var board = (load("res://scenes/ui/case_board.tscn") as PackedScene).instantiate()
	tree.root.add_child(board)
	board.get_node("BoardCanvas").panel = board
	var schema: Dictionary = chapter.get("board", {})
	var model := CaseBoardState.new()
	model.configure(schema)
	var registry := EvidenceRegistry.new()
	registry.configure(chapter.get("clues", []))
	if full:
		var ids: Array = []
		for clue in chapter.get("clues", []):
			ids.append(String((clue as Dictionary).get("id", "")))
		registry.apply_committed_event({"action_count": 1, "grant_clues": ids})
		for slot in schema.get("slots", []):
			for node in schema.get("nodes", []):
				model.place_node(String((slot as Dictionary).get("id", "")), String((node as Dictionary).get("id", "")))
		for relation in schema.get("allowed_relations", []):
			model.add_relation(String(relation.get("from", "")), String(relation.get("relation", "")),
				String(relation.get("to", "")))
	board.configure(model, schema, registry, chapter.get("clues", []))
	board.set_question(String(chapter.get("central_question", "")))
	return board


func _report(tree: SceneTree, chapter: Dictionary):
	var panel = (load("res://scenes/ui/report_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.get_node("ReportCanvas").panel = panel
	panel.configure(chapter.get("reports", []), chapter.get("clues", []))
	panel.set_question(String(chapter.get("central_question", "")))
	return panel


func _free(tree: SceneTree, node: Node) -> void:
	tree.root.remove_child(node)
	node.free()


func _chapter_paths() -> Array:
	return _load_json("res://content/chapters.json").get("chapters", [])


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}
