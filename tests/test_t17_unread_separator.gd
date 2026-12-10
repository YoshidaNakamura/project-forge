extends RefCounted

## T17 (10/12/2026, Minh via System Asus): N4 of the T15 stranger review of
## build 100. The report's "not yet read" note joined card names with an
## ASCII ", " in every language. Japanese and Chinese card names carry their
## own commas (ja "架台2-4、23:14に空", zh "2-4 号托架，23:14 已空"), so in
## those two the borders between names could not be seen. Written by Claude
## from the review and the brief, before the code.
##
## Spec:
## - ja: each name in 「」, joined by 、: 未読：「架台2-4、23:14に空」、「一段上の操作者欄」。
## - zh_CN: each name in “”, joined by 、: 尚未查阅：“2-4 号托架，23:14 已空”、“操作员一栏，上一级”。
## - Every other language keeps "A, B" as before.
## - The brackets and 、 are in the cut Fusion Pixel face of that language.
## - With every unread card of shift one listed, the note still fits its
##   box in ja and zh_CN at 100%.

const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const ReportPanel := preload("res://scripts/ui/report_panel.gd")
const PANEL := "res://scenes/ui/report_panel.tscn"
const FACES := {"ja": "res://assets/fonts/fusion_pixel_ja.otf", "zh_CN": "res://assets/fonts/fusion_pixel_zh_hans.otf"}


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_two_names(a, tree, "ja", {"c1": "架台2-4、23:14に空", "c2": "一段上の操作者欄"},
		"未読：「架台2-4、23:14に空」、「一段上の操作者欄」。")
	_two_names(a, tree, "zh_CN", {"c1": "2-4 号托架，23:14 已空", "c2": "操作员一栏，上一级"},
		"尚未查阅：“2-4 号托架，23:14 已空”、“操作员一栏，上一级”。")
	_two_names(a, tree, "en", {"c1": "Bay 2-4 empty", "c2": "One rank up"},
		"NOT YET READ: Bay 2-4 empty, One rank up.")
	# Vietnamese keeps the comma, in its own translation of the note.
	_two_names(a, tree, "vi", {"c1": "A", "c2": "B"}, "")
	# A region falls back to its language.
	a.equals(ReportPanel.unread_list(["A、B", "C"], "ja_JP"), "「A、B」、「C」", "N4: ja_JP lists as ja")
	a.equals(ReportPanel.unread_list(["A", "B"], "pt_BR"), "A, B", "N4: pt_BR keeps the comma")
	_glyphs(a)
	_all_of_shift_one_fits(a, tree)
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")


func _panel(tree: SceneTree):
	var panel = (load(PANEL) as PackedScene).instantiate()
	tree.root.add_child(panel)
	panel.get_node("ReportCanvas").panel = panel
	return panel


## `want` "" = the language's own note with "A, B" in it.
func _two_names(a, tree: SceneTree, lang: String, titles: Dictionary, want: String) -> void:
	TranslationServer.set_locale(lang)
	if want.is_empty():
		want = String(TranslationServer.translate("NOT YET READ: %s.")) % "A, B"
	var panel = _panel(tree)
	panel.clue_titles = titles
	panel.show_review_warning(["c1", "c2"])
	var text := String((panel.get_node("ReviewWarning") as Label).text)
	a.equals(text, want, "[%s] N4: the unread note's names are set apart in the language's own way" % lang)
	tree.root.remove_child(panel)
	panel.free()
	TranslationServer.set_locale("en")


func _glyphs(a) -> void:
	for lang in FACES:
		var font := load(String(FACES[lang])) as Font
		for ch in ["、", "「", "」"] if lang == "ja" else ["、", "“", "”"]:
			a.is_true(font != null and font.has_char(String(ch).unicode_at(0)),
				"[%s] N4: the cut face draws %s" % [lang, ch])


func _all_of_shift_one_fits(a, tree: SceneTree) -> void:
	for lang in FACES:
		var chapter: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://localization/content/%s/chapter_1.json" % lang))
		if typeof(chapter) != TYPE_DICTIONARY:
			a.is_true(false, "[%s] chapter_1 overlay reads" % lang)
			continue
		var titles := {}
		for key in (chapter as Dictionary):
			if String(key).begins_with("clues.") and String(key).ends_with(".title"):
				titles[String(key)] = String(chapter[key])
		TranslationServer.set_locale(lang)
		FontFallbacks.apply(lang)
		var panel = _panel(tree)
		panel.clue_titles = titles
		panel.show_review_warning(titles.keys())
		var label := panel.get_node("ReviewWarning") as Label
		var font: Font = label.get_theme_font("font")
		var size: int = label.get_theme_font_size("font_size")
		var lines := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, label.size.x, size).y
		a.is_true(titles.size() == 6 and lines <= label.size.y,
			"[%s] N4: all %d unread names fit the box (%.0f <= %.0f): %s" % [lang, titles.size(), lines, label.size.y, label.text])
		tree.root.remove_child(panel)
		panel.free()
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")
