extends RefCounted

## T18 (10/12/2026, Minh via System Asus; Copilot CP-B101 finding): T16 put
## new words on screen in nine languages: the opening's key and goal lines
## and the key strip's "W A S D / arrows <move>". No test measured them
## outside English: test_opening_options_fit only measures the options'
## who/where/step (the goal line is shared and was skipped), and T16's strip
## check boots English once. Written by Claude before any change.
##
## Spec, in every language the game ships, in the face the game sets that
## language in (FontFallbacks.apply):
## - The opening's key line (OPENING_WHERE) and goal line (OPENING_GOAL) each
##   fit the opening's 600 px row (opening_options_fit's ROW_PX: 640 less the
##   box's margins and padding) at the opening's 12 px.
## - The room's key strip (W A S D / four arrows + "move", E + "interact",
##   ESC or P + "pause"), keyboard and pad, sits inside the 640 px screen
##   with at least 4 px to spare on each side.
## - At the 1.6x the itch embed draws at (1024x576 canvas at 100% DPR,
##   docs/reviews/T17-n6-embed-scale.md) the layout is still measured in the
##   640x360 canvas (stretch canvas_items), but a vector face (Fusion Pixel,
##   ja/zh) is drawn at 19-20 px. So each width is measured again at 20 px
##   and divided by 1.6, and must fit the same row: the glyphs drawn at that
##   scale do not run past the box the 12 px layout made.

const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const Demo := preload("res://tests/test_demo_shift1.gd")
const LANGS := ["en", "de", "es", "fr", "ja", "pt_BR", "ru", "vi", "zh_CN"]
const ROW_PX := 600.0
const SIZE := 12
const EMBED_SCALE := 1.6
const SIDE := 4.0

var _d = null


func run(a) -> void:
	var consts: Dictionary = load("res://scripts/app/main.gd").get_script_constant_map()
	var lines := [String(consts.get("OPENING_WHERE", "")), String(consts.get("OPENING_GOAL", ""))]
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	for lang in LANGS:
		TranslationServer.set_locale(lang)
		FontFallbacks.apply("" if lang == "en" else lang)
		var font := _font()
		for english in lines:
			var line := String(TranslationServer.translate(english))
			_fits(a, font, line, ROW_PX, "[%s] opening '%s'" % [lang, line])
		_strip(a, lang)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")
	FontFallbacks.apply("")


func _font() -> Font:
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.default_font != null:
		return theme.default_font
	return ThemeDB.fallback_font


func _width(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _fits(a, font: Font, text: String, room: float, what: String) -> void:
	var at_12 := _width(font, text, SIZE)
	var at_embed := _width(font, text, 20) / EMBED_SCALE
	a.is_true(at_12 <= room, "%s fits at 12 px: %.0f <= %.0f" % [what, at_12, room])
	a.is_true(at_embed <= room, "%s fits drawn at 1.6x: %.1f <= %.0f" % [what, at_embed, room])


## The strip as HudCanvas sums it, with the words measured at `size` and
## brought back to canvas px.
func _strip_width(canvas, font: Font, size: int, scale: float) -> float:
	var total := 0.0
	var pairs: Array = canvas.controls_strip_pairs()
	for pair in pairs:
		for key in pair[0]:
			var k := String(key)
			if k == canvas.STRIP_OR:
				total += _width(font, k, size) / scale + 2.0 + 2.0
			elif UiDraw.ARROWS.has(k):
				total += 12.0 + 2.0
			else:
				total += maxf(12.0, _width(font, k, size) / scale + 6.0) + 2.0
		total += 3.0 + _width(font, String(pair[1]), size) / scale
	return total + 12.0 * (pairs.size() - 1)


func _strip(a, lang: String) -> void:
	var root := "user://saves_test_t18_strip_%s_%d" % [lang, Time.get_ticks_usec()]
	var s = SettingsService.new(root + "_settings.json")
	s.set_language(lang)
	s.save_settings()
	var main = _d._boot(a, root)
	if main == null:
		return
	main._dismiss_title()
	var canvas = main.hud.get_node("HudCanvas")
	var font: Font = canvas.get_theme_default_font()
	for on_pad in [false, true]:
		InputGlyphs.pad = on_pad
		var tag := "[%s%s] strip" % [lang, " pad" if on_pad else ""]
		var total: float = canvas._strip_total_width(font)
		a.is_true(absf(_strip_width(canvas, font, SIZE, 1.0) - total) < 0.5,
			"%s: the test sums the strip as the canvas does (%.1f vs %.1f)" % [tag, _strip_width(canvas, font, SIZE, 1.0), total])
		var plate: Rect2 = canvas._controls_strip_plate(total)
		a.is_true(plate.position.x >= SIDE and plate.end.x <= 640.0 - SIDE,
			"%s fits the screen at 12 px: %s (%.0f px wide)" % [tag, str(plate), plate.size.x])
		var drawn: Rect2 = canvas._controls_strip_plate(_strip_width(canvas, font, 20, EMBED_SCALE))
		a.is_true(drawn.position.x >= SIDE and drawn.end.x <= 640.0 - SIDE,
			"%s fits drawn at 1.6x: %s" % [tag, str(drawn)])
	InputGlyphs.pad = false
	_d._cleanup(main)
