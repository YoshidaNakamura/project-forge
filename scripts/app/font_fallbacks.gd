extends RefCounted

## Chinese and Japanese through Forge Pixel: the game's own face draws Latin,
## Vietnamese and Cyrillic, and hands any character it lacks to its
## fallbacks - Fusion Pixel 12px cut to the characters each translation
## prints (tools/subset_cjk_font.py). Both faces are always there, so the
## LANGUAGE picker can name 简体中文 and 日本語 in any language; the chosen
## one goes first, because a Han character drawn the Chinese way reads wrong
## in Japanese and the other way round.
##
## In Chinese and Japanese the language's own Fusion Pixel face leads, and
## Forge Pixel only backs it up (T12, 10/12): Forge Pixel's capitals stand
## 7 px, Fusion Pixel's Han and kana 11 px, so a key letter, a name or a
## digit in a CJK line looked half-height ("O 送信", "区画C", "レーン2").
## Fusion Pixel ships its own Latin and digits, drawn to sit beside its
## CJK (capitals and digits 9 px), and the cut keeps them. So in those two
## languages the theme's default font and the wide headings' variation are
## the language's face; everywhere else they are Forge Pixel, as before.
## The headings lose their wide spacing in Chinese and Japanese (Han and
## kana were never spaced; a spaced Latin word in a CJK heading stood out).
##
## A face not yet cut (no file) is skipped: the game runs without it, and
## tests/test_cjk_coverage.gd says what is missing.
##
## Han and kana fill that fallback line. One pixel of air sits above the
## line and one below it, not between glyphs and not a scale of them.
## Latin, Vietnamese and Cyrillic are drawn by Forge Pixel, so their pitch
## stays the base face's height. The amounts are absolute: applying again,
## or switching language, does not stack. In Chinese and Japanese every line
## is the lead face's, so every line has that air.

const FORGE_PIXEL := "res://assets/fonts/forge_pixel.fnt"
## The headings' face - Forge Pixel spaced wide, a FontVariation. A
## variation does not lend its base font's fallbacks, so it carries its own:
## without them the shift log's headings drew Chinese as boxes (19/10).
const VARIANTS := ["res://assets/fonts/forge_pixel_wide.tres"]
## The project theme, whose default font every Label, Button and panel asks.
const THEME := "res://assets/ui/forge_theme.tres"
## The wide headings' glyph spacing in the languages Forge Pixel leads.
const WIDE_SPACING := 2
## The fonts given fallbacks here, held: the resource cache keeps only weak
## references, so a face nothing else holds yet (the wide variation, loaded
## on demand by the panels) would be freed with its fallbacks and reloaded
## bare - the shift log's headings drew Chinese as boxes that way (19/10).
static var _held: Array[Font] = []
## The theme whose default font was set, held for the same reason.
static var _theme: Theme = null

const FACES := {
	"zh_CN": "res://assets/fonts/fusion_pixel_zh_hans.otf",
	"ja": "res://assets/fonts/fusion_pixel_ja.otf",
}
## Air above and below a fallback line, in pixels. One and one, so a line
## holding Chinese or Japanese is the glyph plus that air: between size + 1
## and size + 2 (14 at 12, 16 at 15, 19 at 18). One pair for every size,
## applied as absolute spacing, so a size first used after apply() matches
## and nothing stacks.
const AIR_ABOVE := 1
const AIR_BELOW := 1


static func apply(locale: String) -> void:
	var base := load(FORGE_PIXEL) as FontFile
	if base == null:
		return
	var order: Array[String] = ["zh_CN", "ja"]
	if locale == "ja":
		order = ["ja", "zh_CN"]
	var fallbacks: Array[Font] = []
	for code in order:
		var face := face_for(code)
		if face != null:
			fallbacks.append(_with_line_air(face))
	base.fallbacks = fallbacks
	_held.clear()
	_held.append(base)
	# The face that leads: the language's own where it is cut, else Forge Pixel.
	var lead: Font = base
	var lead_face: FontFile = face_for(locale) if FACES.has(locale) else null
	if lead_face != null:
		var behind: Array[Font] = []
		behind.append_array(fallbacks.slice(1))
		behind.append(base)
		# A variation of its own: the one in Forge Pixel's fallbacks must not
		# fall back to Forge Pixel (a cycle).
		var varied := _with_line_air(lead_face)
		varied.fallbacks = behind
		lead = varied
	_held.append(lead)
	var theme := ThemeDB.get_project_theme()
	if theme == null:
		theme = load(THEME) as Theme
	if theme != null:
		theme.default_font = lead
		_theme = theme
	for path in VARIANTS:
		var variant := load(path) as FontVariation
		if variant == null:
			continue
		if lead_face != null:
			variant.base_font = lead_face
			variant.spacing_glyph = 0
			variant.spacing_top = AIR_ABOVE
			variant.spacing_bottom = AIR_BELOW
			variant.fallbacks = (lead as FontVariation).fallbacks
		else:
			variant.base_font = base
			variant.spacing_glyph = WIDE_SPACING
			variant.spacing_top = 0
			variant.spacing_bottom = 0
			variant.fallbacks = fallbacks
		_held.append(variant)


## The cut face for a language, set to draw as pixels: no smoothing, whole
## pixel positions. Null when it has not been cut.
static func face_for(code: String) -> FontFile:
	var path := String(FACES.get(code, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var face := load(path) as FontFile
	if face == null:
		return null
	face.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	face.hinting = TextServer.HINTING_NONE
	face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	face.generate_mipmaps = false
	face.multichannel_signed_distance_field = false
	return face


## The cut face plus line air. Spacing is on the variation, so it is added
## when a size cache is created later, and the glyph bearings stay put:
## a mixed line keeps one baseline with Forge Pixel.
static func _with_line_air(face: FontFile) -> FontVariation:
	var varied: FontVariation = FontVariation.new()
	varied.base_font = face
	varied.spacing_top = AIR_ABOVE
	varied.spacing_bottom = AIR_BELOW
	return varied
