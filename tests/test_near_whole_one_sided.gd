extends RefCounted

## Lô 38 (hidden, written from the spec in BRIEF-NEAR-WHOLE.md before any code change):
## a canvas just UNDER a whole scale must not take integer stretch (Godot would draw
## at the floor, 1x inside a 1133x637 canvas). Just over a whole scale still does.

const SettingsService := preload("res://scripts/app/settings_service.gd")

# [width, height, display, web, expect_integer, note]
const CASES := [
	[1133, 637, "window", true, false, "CrazyGames 907x510 frame at dpr 1.25 (1.77)"],
	[1152, 648, "window", true, false, "itch embed at 90% zoom (1.8)"],
	[1260, 709, "window", false, false, "desktop window a little under 2x (1.97)"],
	[1280, 720, "window", true, true, "exact 2x web"],
	[1280, 720, "window", false, true, "exact 2x desktop"],
	[1300, 731, "window", false, true, "2.03 desktop"],
	[1360, 765, "window", true, true, "2.125 web"],
	[1919, 1079, "window", false, false, "2.997 is below 3; the floor would waste a third"],
	[1920, 1080, "window", false, true, "exact 3x"],
	[640, 360, "window", false, true, "exact 1x"],
	[700, 394, "window", false, true, "1.09 desktop"],
	[1000, 563, "window", false, false, "1.56 desktop"],
	[1536, 864, "window", false, false, "2.4 desktop keeps the fraction"],
	[1600, 900, "window", true, true, "2.5 web is 2x and above: integer"],
	[1133, 637, "crisp", true, true, "crisp is integer anywhere"],
	[1260, 709, "crisp", false, true, "crisp is integer anywhere"],
	[1000, 563, "crisp", false, true, "crisp is integer anywhere"],
]


func run(a) -> void:
	var whole := Window.CONTENT_SCALE_STRETCH_INTEGER
	var fraction := Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	for c in CASES:
		var size := Vector2i(int(c[0]), int(c[1]))
		var want: Window.ContentScaleStretch = whole if bool(c[4]) else fraction
		var got := SettingsService.stretch_for(size, String(c[2]), bool(c[3]))
		a.equals(got, want, "stretch_for %dx%d %s web=%s: %s" % [size.x, size.y, c[2], c[3], c[5]])
