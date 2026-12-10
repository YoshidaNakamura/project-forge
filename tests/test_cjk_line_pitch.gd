extends RefCounted

## Batch 60 (written by Claude, Game Lab, from the spec before Cursor's run).
## Seen on screen 26/11 (web demo and Epic exe, ja and zh_CN, text size
## 100%): lines of Japanese and Chinese sit so close that one line's foot
## touches the next line's head; Latin lines have air because most letters
## are shorter than the line. Measured: a 12 px line pitch for 12 px glyphs.
##
## Spec:
## - With FontFallbacks.apply() done, a paragraph whose lines hold Chinese or
##   Japanese characters, measured through the game's faces (Forge Pixel and
##   its wide variation), has a line pitch of at least size + 1 and at most
##   size + 2, at the three body sizes the text scale gives (12, 15, 18).
##   Batch 71 (27/11): the first spec asked 3 to 6 px at 12. Measured on the
##   whole suite, 6 px of air broke 82 fixed boxes, 4 px 51, 3 px 41, and
##   2 px only the 7 of the final-choice panel - so the spec is 1 to 2 px.
## - Lines of Latin, Vietnamese or Cyrillic only keep today's pitch (the
##   face's own height) in every language but Chinese and Japanese.
##   T12 (10/12): in those two the language's Fusion Pixel face leads the
##   theme font and the wide headings (its own Latin sits beside its CJK),
##   so every line there - Latin-only ones too - has the CJK pitch, size + 1
##   to size + 2. Measured through the faces the game really sets text in:
##   the project theme's default font and the wide variation.
## - Calling apply() again, or changing language back and forth, does not
##   change the pitch again (nothing accumulates).

const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const BASE := "res://assets/fonts/forge_pixel.fnt"
const WIDE := "res://assets/fonts/forge_pixel_wide.tres"
const SIZES := [12, 15, 18]
const CJK := {
	"ja": "封印は破られている。記録係が署名した",
	"zh_CN": "封条已被破坏。记录员签了字",
}
const PLAIN := {
	"en": "Seal C-17 is broken, Mara signed it",
	"vi": "Niêm phong C-17 đã bị phá, Mara đã ký",
	"ru": "Пломба C-17 сломана, Мара подписала",
}


func run(a) -> void:
	_plain_before(a)
	for locale in ["ja", "zh_CN"]:
		FontFallbacks.apply(locale)
		_cjk(a, locale, "after apply")
		_plain(a, locale)
	# Nothing accumulates.
	for round in 3:
		FontFallbacks.apply("ja")
		FontFallbacks.apply("en")
		FontFallbacks.apply("zh_CN")
	FontFallbacks.apply("ja")
	_cjk(a, "ja", "after ten more apply() calls")
	FontFallbacks.apply("zh_CN")
	_cjk(a, "zh_CN", "after ten more apply() calls")
	_plain(a, "zh_CN")
	FontFallbacks.apply("en")
	_plain(a, "en")


func _pitch(font: Font, line: String, size: int) -> float:
	var one := font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).y
	var three := font.get_multiline_string_size(line + "\n" + line + "\n" + line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).y
	return (three - one) / 2.0


## The faces the game sets words in: the project theme's default font (Forge
## Pixel, or the language's face in Chinese and Japanese) and the wide
## headings' variation.
func _faces() -> Array:
	var theme := ThemeDB.get_project_theme()
	var faces := [theme.default_font if theme != null else load(BASE)]
	if ResourceLoader.exists(WIDE):
		faces.append(load(WIDE))
	return faces


func _name(font: Font) -> String:
	return font.resource_path.get_file() if not font.resource_path.is_empty() else "theme font"


func _cjk(a, locale: String, when: String) -> void:
	for font in _faces():
		for size in SIZES:
			var pitch := _pitch(font, String(CJK[locale]), size)
			var low := float(size + 1)
			var high := float(size + 2)
			a.is_true(pitch >= low and pitch <= high,
				"[%s %s, size %d, %s] a line of its characters is %.1f px from the next (want %d to %d)"
				% [locale, when, size, _name(font), pitch, int(low), int(high)])
			# A box that wraps the same text measures the same pitch.
			var wrapped := String(CJK[locale]).repeat(6)
			var paragraph := TextParagraph.new()
			paragraph.width = 300.0
			paragraph.add_string(wrapped, font, size)
			if paragraph.get_line_count() >= 2:
				var per_line := paragraph.get_size().y / paragraph.get_line_count()
				a.is_true(per_line >= low and per_line <= high,
					"[%s %s, size %d, %s] wrapped lines are %.1f px each (want %d to %d)"
					% [locale, when, size, _name(font), per_line, int(low), int(high)])
			else:
				a.is_true(false, "[%s] the wrapped sample breaks into lines" % locale)


func _plain(a, chosen: String) -> void:
	for font in _faces():
		for size in SIZES:
			if CJK.has(chosen):
				for code in PLAIN:
					var pitch := _pitch(font, String(PLAIN[code]), size)
					a.is_true(pitch >= size + 1 and pitch <= size + 2,
						"[chosen %s, size %d, %s] a %s line has the CJK pitch, %.1f px (want %d to %d)"
						% [chosen, size, _name(font), code, pitch, size + 1, size + 2])
				continue
			for code in PLAIN:
				a.equals(_pitch(font, String(PLAIN[code]), size), font.get_height(size),
					"[chosen %s, size %d, %s] a %s line keeps the face's own pitch"
					% [chosen, size, _name(font), code])
				a.equals(font.get_height(size), float(size),
					"[chosen %s, size %d, %s] the face's own height is its size" % [chosen, size, _name(font)])


func _plain_before(a) -> void:
	FontFallbacks.apply("en")
	_plain(a, "en")
