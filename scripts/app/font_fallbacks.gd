extends RefCounted

## Chinese and Japanese through Forge Pixel: the game's own face draws Latin,
## Vietnamese and Cyrillic, and hands any character it lacks to its
## fallbacks - Fusion Pixel 12px cut to the characters each translation
## prints (tools/subset_cjk_font.py). Both faces are always there, so the
## LANGUAGE picker can name 简体中文 and 日本語 in any language; the chosen
## one goes first, because a Han character drawn the Chinese way reads wrong
## in Japanese and the other way round.
##
## A face not yet cut (no file) is skipped: the game runs without it, and
## tests/test_cjk_coverage.gd says what is missing.
##
## Han and kana fill that fallback line, so the pitch is the glyph itself.
## Each cut face is wrapped with air above and below the line, not between
## glyphs and not a scale of them. Latin, Vietnamese and Cyrillic are drawn
## by Forge Pixel, so their pitch stays the base face's height. The amounts
## are absolute: applying again, or switching language, does not stack.

const FORGE_PIXEL := "res://assets/fonts/forge_pixel.fnt"
## The headings' face - Forge Pixel spaced wide, a FontVariation. A
## variation does not lend its base font's fallbacks, so it carries its own:
## without them the shift log's headings drew Chinese as boxes (19/10).
const VARIANTS := ["res://assets/fonts/forge_pixel_wide.tres"]
## The fonts given fallbacks here, held: the resource cache keeps only weak
## references, so a face nothing else holds yet (the wide variation, loaded
## on demand by the panels) would be freed with its fallbacks and reloaded
## bare - the shift log's headings drew Chinese as boxes that way (19/10).
static var _held: Array[Font] = []

const FACES := {
	"zh_CN": "res://assets/fonts/fusion_pixel_zh_hans.otf",
	"ja": "res://assets/fonts/fusion_pixel_ja.otf",
}
## Air above and below a fallback line. The face's own height is 12 at 12,
## 14 at 15 and 17 at 18, so a flat 5px left size 18 at 22. 3 + 3 is the
## extra that lands inside every range at once: 18 at 12 (12+6), 21 at 15
## and 23 at 18 (17+6). One pair for every size, applied as absolute
## spacing, so a size first used after apply() matches and nothing stacks.
const AIR_ABOVE := 3
const AIR_BELOW := 3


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
	for path in VARIANTS:
		var variant := load(path) as Font
		if variant != null:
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
