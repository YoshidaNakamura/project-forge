extends RefCounted

## Every token the interface writes content in reads on its panels (studio
## review round 2, R2-08): at least 4.5:1 against PANEL (WCAG's AA for body
## text). FAINT is for what is disabled or decorative and is not held to it.

const CONTENT := ["INK", "DIM", "HEAD", "OK", "CAUTION", "ALERT", "DANGER", "COST", "FREE"]
const MINIMUM := 4.5


func run(a) -> void:
	var tokens: Dictionary = (load("res://scripts/ui/ui_palette.gd") as Script).get_script_constant_map()
	for token in CONTENT:
		a.is_true(tokens.has(token), "UiPalette has %s" % token)
		if not tokens.has(token):
			continue
		var ratio := _contrast(tokens[token], UiPalette.PANEL)
		a.is_true(ratio >= MINIMUM, "%s reads on PANEL (%.2f:1)" % [token, ratio])


static func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var channels := [c.r, c.g, c.b]
	for i in 3:
		var v: float = channels[i]
		channels[i] = v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
