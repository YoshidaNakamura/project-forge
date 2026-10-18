extends RefCounted

## Forge Pixel carries the letters the language plan needs (docs/i18n-plan.md,
## phases 1 to 3): every Vietnamese letter with every tone, Latin-1 and the
## Latin Extended-A letters of Spanish, Portuguese, French and German, and the
## Russian alphabet. A
## missing glyph does not fail loudly in the game: the engine quietly draws
## it in a fallback face, a web sans at the wrong size in the middle of a
## pixel line. So every promised code point is checked here, against the
## font itself, and a long Vietnamese line is measured as the game sets it.
##
## The list is the generator's REQUIRED (tools/generate_pixel_font.py).

const FONT_PATH := "res://assets/fonts/forge_pixel.fnt"
const SIZE := 12
## The line every layout is measured with, unchanged by the accents: 12 px,
## baseline 9 px down. The glyph cell has a third row of mark room that hangs
## one pixel above the line box, into the air row of the line above.
const LINE_HEIGHT := 12
const ASCENT := 9
const OVERHANG := 1
const THEME_PATH := "res://assets/ui/forge_theme.tres"

const RANGES := [
	[0x00A0, 0x00FF],   # Latin-1 Supplement
	[0x0100, 0x017F],   # Latin Extended-A
	[0x1EA0, 0x1EF9],   # Vietnamese
	[0x0410, 0x044F],   # Russian А-я
]
const SINGLES := [
	0x01A0, 0x01A1, 0x01AF, 0x01B0,   # O and U with horn
	0x1E9E, 0x2013, 0x2018, 0x2019, 0x201A, 0x201C, 0x201D, 0x201E,
	0x2022, 0x2026, 0x2039, 0x203A, 0x20AC,
	0x0401, 0x0451, 0x2116,           # Ё ё №
]
## Code points that are present but draw nothing and take no room.
const ZERO_ADVANCE := [0x00AD]   # soft hyphen

## Each line with its marks taken off. Marks never sit in the advance of
## a letter's neighbours, so the marked line may only be a little wider -
## stacked tones and horns add a column here and there - never narrower.
const LINES := [
	["Trăm năm trong cõi người ta, chữ tài chữ mệnh khéo là ghét nhau.",
		"Tram nam trong coi nguoi ta, chu tai chu menh kheo la ghet nhau."],
	["Đêm nay, hồ sơ nói không có gì xảy ra. Boong tàu nói khác.",
		"Dem nay, ho so noi khong co gi xay ra. Boong tau noi khac."],
	["HỒ SƠ VỤ ÁN: KẾT THÚC ĐÚNG VỚI HỒ SƠ. NGƯỜI KÝ: MARA VALE.",
		"HO SO VU AN: KET THUC DUNG VOI HO SO. NGUOI KY: MARA VALE."],
]


func run(a) -> void:
	var font := load(FONT_PATH) as FontFile
	a.is_true(font != null, "Forge Pixel loads as a FontFile")
	if font == null:
		return
	_test_every_code_point(a, font)
	_test_line_metrics(a, font)
	_test_rich_text_keeps_the_overhang(a)
	_test_vietnamese_lines(a, font)
	_test_stacked_tones_keep_the_letter_width(a, font)


## A stacked tone (Ễ Ẫ ễ ẫ ...) may overhang the letter by a column but must
## not widen its advance beyond that: "DIỄN" opened a gap after the Ễ when
## the tilde's reach set the advance (18/10).
func _test_stacked_tones_keep_the_letter_width(a, font: FontFile) -> void:
	for pair in [["E", "Ễ"], ["A", "Ẫ"], ["e", "ễ"], ["a", "ẫ"], ["O", "Ỗ"], ["o", "ỗ"]]:
		var base := font.get_string_size(String(pair[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var stacked := font.get_string_size(String(pair[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		a.is_true(stacked <= base + 1.0, "%s advances at most a column past %s (%d vs %d)" % [pair[1], pair[0], stacked, base])


func _required() -> Array[int]:
	var out: Array[int] = []
	for range_pair in RANGES:
		for cp in range(range_pair[0], range_pair[1] + 1):
			out.append(cp)
	for cp in SINGLES:
		out.append(cp)
	return out


func _test_every_code_point(a, font: FontFile) -> void:
	var missing: Array[String] = []
	var no_advance: Array[String] = []
	for cp in _required():
		if not font.has_char(cp):
			missing.append("U+%04X %s" % [cp, String.chr(cp)])
			continue
		var advance := font.get_char_size(cp, SIZE).x
		if cp in ZERO_ADVANCE:
			continue
		if advance <= 0.0:
			no_advance.append("U+%04X %s" % [cp, String.chr(cp)])
	a.is_true(missing.is_empty(), "Forge Pixel has a glyph for every promised code point (missing: %s)" % ", ".join(missing))
	a.is_true(no_advance.is_empty(), "Every promised glyph takes room (none: %s)" % ", ".join(no_advance))


func _test_line_metrics(a, font: FontFile) -> void:
	a.equals(roundi(font.get_height(SIZE)), LINE_HEIGHT, "Forge Pixel's line is still 12 px")
	a.equals(roundi(font.get_ascent(SIZE)), ASCENT, "Forge Pixel's baseline is still 9 px down")
	# The face is drawn for 12 px: asked at 12 it must not scale.
	a.equals(roundi(font.get_char_size("H".unicode_at(0), SIZE).x), 6, "H advances its five columns and one of tracking at 12 px")


## A RichTextLabel clips to its rect, so the first line of a dialogue body or
## the shift log would lose the top row of Ấ or Ở without a pixel of margin
## above it. Labels and buttons do not clip.
func _test_rich_text_keeps_the_overhang(a) -> void:
	var theme := load(THEME_PATH) as Theme
	a.is_true(theme != null and theme.has_stylebox("normal", "RichTextLabel"),
			"The theme gives RichTextLabel its own box")
	if theme == null or not theme.has_stylebox("normal", "RichTextLabel"):
		return
	var top := theme.get_stylebox("normal", "RichTextLabel").get_margin(SIDE_TOP)
	a.is_true(top >= OVERHANG, "RichTextLabel leaves room for a capital's marks above its first line (%.0f px)" % top)


func _test_vietnamese_lines(a, font: FontFile) -> void:
	for pair in LINES:
		var marked: String = pair[0]
		var plain: String = pair[1]
		var width := font.get_string_size(marked, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		var plain_width := font.get_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		# The engine sets the line from Forge Pixel's own advances; a
		# fallback face would change the sum.
		var sum := 0.0
		for i in marked.length():
			sum += font.get_char_size(marked.unicode_at(i), SIZE).x
		a.is_true(absf(width - sum) <= 1.0,
				"'%s' is set from Forge Pixel's advances (%.0f px, glyphs sum to %.0f)" % [marked, width, sum])
		a.is_true(width >= plain_width and width <= plain_width * 1.1,
				"'%s' is about as wide as its unmarked letters (%.0f px vs %.0f)" % [marked, width, plain_width])
		var per_char := width / float(marked.length())
		a.is_true(per_char >= 3.5 and per_char <= 6.0,
				"'%s' averages a sensible advance (%.2f px a character)" % [marked, per_char])
		var size := font.get_string_size(marked, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE)
		a.equals(roundi(size.y), LINE_HEIGHT, "'%s' stays one line tall" % marked)
