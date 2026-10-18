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

const FORGE_PIXEL := "res://assets/fonts/forge_pixel.fnt"
const FACES := {
	"zh_CN": "res://assets/fonts/fusion_pixel_zh_hans.otf",
	"ja": "res://assets/fonts/fusion_pixel_ja.otf",
}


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
			fallbacks.append(face)
	base.fallbacks = fallbacks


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
