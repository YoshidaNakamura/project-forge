extends RefCounted

## T12 (10/12, written before the fix). Seen on the FS1 end card and in the
## intro: in Japanese and Chinese lines the key letter "O", the "C" of 区画C,
## "Mara Vale", "SB-17", the "2" of レーン2 look half the height of the
## characters beside them. Measured (cloud render, 12 px): Forge Pixel's
## capitals stand 7 px, Fusion Pixel's Han and kana 11 px. Nothing is
## scaled wrong - the two faces were never drawn to sit together. Fusion
## Pixel ships its own Latin and digits, drawn to sit beside its CJK
## (capitals 9 px, digits 9 px).
##
## Spec:
## - In ja and zh_CN, the game's faces (the theme's default font and the
##   wide headings' variation) draw every character of a mixed line -
##   Latin letters, digits, punctuation, Han, kana - in that language's
##   Fusion Pixel face, so a key letter or a name is that face's 9 px.
## - Every other language keeps Forge Pixel for Latin, Vietnamese and
##   Cyrillic, as before.
## - Switching language back and forth puts each language's face back.
## - The cut faces carry every printable ASCII character and every
##   character Forge Pixel draws that Fusion Pixel has, so text the
##   translation did not write (a licence, a code, a number) stays in one
##   face too.

const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const WIDE := "res://assets/fonts/forge_pixel_wide.tres"
const MIXED := {
	"ja": "O 記録 - 区画C、Mara Vale、SB-17、レーン2",
	"zh_CN": "O 记录 - C区、Mara Vale、SB-17、2号",
}
const PLAIN := "O send - Bay C, Mara Vale, SB-17, Lane 2"


func run(a) -> void:
	for code in MIXED:
		if FontFallbacks.face_for(code) == null:
			a.is_true(false, "%s face is cut" % code)
			continue
		FontFallbacks.apply(code)
		var face_name := FontFallbacks.face_for(code).get_font_name()
		for font in _game_faces():
			_one_face(a, font, MIXED[code], face_name, "%s %s" % [code, _label(font)])
			_one_face(a, font, PLAIN, face_name, "%s, a Latin-only line, %s" % [code, _label(font)])
	for code in ["en", "vi", "ru", ""]:
		FontFallbacks.apply(code)
		for font in _game_faces():
			_one_face(a, font, PLAIN, "Forge Pixel", "%s %s" % [code if code != "" else "(none)", _label(font)])
	# Back and forth.
	for round in 3:
		FontFallbacks.apply("ja")
		FontFallbacks.apply("en")
		FontFallbacks.apply("zh_CN")
	_one_face(a, _theme_font(), MIXED["zh_CN"], FontFallbacks.face_for("zh_CN").get_font_name(), "zh_CN after switching")
	FontFallbacks.apply("ja")
	_one_face(a, _theme_font(), MIXED["ja"], FontFallbacks.face_for("ja").get_font_name(), "ja after switching")
	FontFallbacks.apply("en")
	_one_face(a, _theme_font(), PLAIN, "Forge Pixel", "en after switching")
	_cut_faces(a)
	FontFallbacks.apply("")


## The faces the game sets words in: the project theme's default font (every
## Label, Button, RichTextLabel and every panel that asks get_theme_font)
## and the wide headings' variation.
func _game_faces() -> Array[Font]:
	var out: Array[Font] = [_theme_font()]
	var wide := load(WIDE) as Font
	if wide != null:
		out.append(wide)
	return out


func _theme_font() -> Font:
	var theme := ThemeDB.get_project_theme()
	if theme == null:
		theme = load("res://assets/ui/forge_theme.tres") as Theme
	return theme.default_font


func _label(font: Font) -> String:
	return "wide headings" if font.resource_path == WIDE else "theme font"


func _one_face(a, font: Font, text: String, want: String, what: String) -> void:
	var ts := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(text, font, 12)
	var wrong := {}
	for g in ts.shaped_text_get_glyphs(line.get_rid()):
		var ch := text.substr(int(g["start"]), int(g["end"]) - int(g["start"]))
		if ch.strip_edges().is_empty():
			continue
		var got := ts.font_get_name(g["font_rid"]) if g["font_rid"].is_valid() else "(none)"
		if got != want:
			wrong[ch] = got
	a.is_true(wrong.is_empty(), "%s: every character in %s (others: %s)" % [what, want, wrong])


func _cut_faces(a) -> void:
	for code in MIXED:
		var face := FontFallbacks.face_for(code)
		if face == null:
			continue
		var missing := ""
		for cp in range(0x21, 0x7F):
			if not face.has_char(cp):
				missing += String.chr(cp)
		a.is_true(missing.is_empty(), "%s cut face carries printable ASCII (missing: %s)" % [code, missing])
