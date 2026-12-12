extends RefCounted

## An empty case board says where evidence comes from. Written by Claude
## (System Asus) on 12/12/2026 before any fix, from an outside playtest of
## shift one (jam entry comment by draco-small-runs, about 05/12): the tester
## read the SEAL LAMP (a free read), opened the board, and found "Nothing
## gathered yet" on both tabs: "If a reading only becomes evidence after a
## comparison ... the game does not say so, and I could not find the step."
##
## The rule the board must state: evidence comes from a COMMIT; a free read
## only goes to the shift log.

const BOARD := "res://scripts/ui/board_canvas.gd"
const SettingsService := preload("res://scripts/app/settings_service.gd")
const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
const LANGS := ["de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const WIDTHS := [120.0, 150.0, 200.0]


func run(a) -> void:
	var script: GDScript = load(BOARD)
	var consts: Dictionary = script.get_script_constant_map()
	a.is_true(consts.has("HOW_TO_GATHER"), "BoardCanvas has a HOW_TO_GATHER line")
	if not consts.has("HOW_TO_GATHER"):
		return
	var how := String(consts["HOW_TO_GATHER"])
	a.is_true(how.contains("COMMIT"), "the line names COMMIT: '%s'" % how)
	a.is_true(how.to_lower().contains("shift log"), "the line names the shift log: '%s'" % how)
	a.is_true(how.length() <= 80, "the line is short (%d characters, at most 80)" % how.length())
	a.equals(String(consts["NOTHING_YET"]), "Nothing gathered yet.", "the first line stays as it was")

	# What the empty pane draws: the first line, then how to gather, wrapped
	# to the pane. The connections tab keeps its own single note.
	var font: Font = ThemeDB.fallback_font
	for width in WIDTHS:
		var lines: PackedStringArray = script.empty_note_lines(font, false, 8, width)
		a.is_true(lines.size() >= 2, "evidence tab, %dpx: at least two lines (got %d)" % [int(width), lines.size()])
		a.equals(lines[0] if lines.size() > 0 else "", "Nothing gathered yet.", "evidence tab, %dpx: opens with the old line" % int(width))
		var joined := " ".join(lines)
		a.is_true(joined.contains("COMMIT") and joined.to_lower().contains("shift log"),
			"evidence tab, %dpx: says how evidence is gathered: '%s'" % [int(width), joined])
		for line in lines:
			var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			a.is_true(w <= width + 1.0, "evidence tab, %dpx: '%s' fits (%dpx)" % [int(width), line, int(w)])
		var links: PackedStringArray = script.empty_note_lines(font, true, 8, width)
		a.equals(" ".join(links), String(consts["NO_LINKS_YET"]), "connections tab, %dpx: only its own note" % int(width))

	# The pane really draws those lines.
	var source := FileAccess.get_file_as_string(BOARD)
	var draw_at := source.find("func _draw_offers")
	var draw_end := source.find("\nfunc ", draw_at + 1)
	a.is_true(draw_at >= 0 and source.substr(draw_at, draw_end - draw_at).contains("empty_note_lines("),
		"_draw_offers draws empty_note_lines")

	# Every language the game ships has the line.
	var pot := FileAccess.get_file_as_string("res://localization/ui.pot")
	a.is_true(pot.contains('msgid "%s"' % how), "ui.pot lists the line")
	for lang in LANGS:
		var po := FileAccess.get_file_as_string("res://localization/ui.%s.po" % lang)
		var at := po.find('msgid "%s"\n' % how)
		a.is_true(at >= 0, "ui.%s.po has the line" % lang)
		if at < 0:
			continue
		var rest := po.substr(at + how.length() + 9)
		var first := rest.get_slice("\n", 0)
		a.is_true(first.begins_with('msgstr "') and first.length() > 12,
			"ui.%s.po translates the line: %s" % [lang, first])
		a.is_true(not first.contains(how), "ui.%s.po: the translation is not the English line" % lang)

	_check_fits_the_pane(a)


## Review round 1 (Copilot CP-BE1): the note is now several lines, so it has
## to fit the EVIDENCE pane's height on a real, empty board: shift one, every
## language the game ships, every TEXT SIZE step. Past 100% the pane can be as
## short as MIN_ROWS rows.
func _check_fits_the_pane(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var file := FileAccess.open("res://content/chapter_1.json", FileAccess.READ)
	var chapter: Dictionary = JSON.parse_string(file.get_as_text())
	file.close()
	var board = (load("res://scenes/ui/case_board.tscn") as PackedScene).instantiate()
	tree.root.add_child(board)
	board.get_node("BoardCanvas").panel = board
	var schema: Dictionary = chapter.get("board", {})
	var model := CaseBoardState.new()
	model.configure(schema)
	var registry := EvidenceRegistry.new()
	registry.configure(chapter.get("clues", []))
	board.configure(model, schema, registry, chapter.get("clues", []))
	board.set_question(String(chapter.get("central_question", "")))
	var font: Font = (board.get_node("EvidenceText") as Label).get_theme_font("font")
	var was := TranslationServer.get_locale()
	for lang in ["en"] + LANGS:
		TranslationServer.set_locale(lang)
		for step in SettingsService.TEXT_SCALES:
			var scale := float(step)
			board.set_text_scale(scale)
			var f: Dictionary = board.board_frame()
			var size := int(f["size"])
			var pane: Rect2 = f["right"]
			var lines: PackedStringArray = BoardCanvas.empty_note_lines(font, false, size, pane.size.x - 9.0 - 8.0)
			var line_step := ceilf(font.get_height(size)) + BoardCanvas.LINE_SPACING
			var bottom := BoardCanvas.first_row_y(pane, f) + float(lines.size() - 1) * line_step + ceilf(font.get_descent(size))
			a.is_true(bottom <= pane.end.y,
				"%s at %d%%: the empty note's %d lines end at y %d, the pane at y %d" % [
					lang, roundi(scale * 100.0), lines.size(), int(bottom), int(pane.end.y)])
	TranslationServer.set_locale(was)
	board.set_text_scale(1.0)
	tree.root.remove_child(board)
	board.free()
