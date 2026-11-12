extends RefCounted

## Lô 22 (hidden, lead 3, written before any fix): three UI translation
## fixes from research\dem-1311\SUA-DICH-75.md that lead 3 confirmed against
## the English and the neighbouring lines. Each must read as below; the rest
## of each file stays as it was. The Russian legend row must still fit the
## pause menu's CONTROLS frame. (ja and zh_CN items were dropped: the ja
## fix needs ザ, which the cut ja face lacks; see lo22\KET-QUA.md.)

const PauseCanvas := preload("res://scripts/ui/pause_canvas.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")

const WANTED := [
	["de", "THE SHIFT MOVED PAST THIS", "DIE SCHICHT IST DARAN VORBEI"],
	["fr", "THE SHIFT MOVED PAST THIS", "LE QUART A DÉPASSÉ CE POINT"],
	["ru", "close or pause", "закрыть или приостановить"],
]


func run(a) -> void:
	for row in WANTED:
		TranslationServer.set_locale(String(row[0]))
		a.equals(TranslationServer.translate(String(row[1])), String(row[2]),
			"[%s] '%s' reads as fixed" % [row[0], row[1]])
	# Neighbours untouched (spot checks).
	TranslationServer.set_locale("ru")
	a.equals(TranslationServer.translate("confirm"), "подтвердить", "[ru] 'confirm' unchanged")
	TranslationServer.set_locale("fr")
	a.equals(TranslationServer.translate(" · B FILE THE REPORT"), " · B DÉPOSER LE RAPPORT", "[fr] the file half unchanged")
	# The Russian legend row inside the CONTROLS frame (464 px, 12 px words).
	TranslationServer.set_locale("ru")
	FontFallbacks.apply("ru")
	var font := load("res://assets/fonts/forge_pixel.fnt") as Font
	var pc = PauseCanvas.new()
	for line in PauseCanvas.KEY_ROWS:
		var width := -22.0
		for item in line:
			width += pc._pair_width(font, InputGlyphs.keys(item[0]), TranslationServer.translate(String(item[1]))) + 22.0
		a.is_true(width <= PauseCanvas.LEGEND.size.x - 8.0,
			"[ru] a CONTROLS row needs %d px of the frame's %d" % [int(width), int(PauseCanvas.LEGEND.size.x)])
	pc.free()
	TranslationServer.set_locale("en")
	FontFallbacks.apply("en")
