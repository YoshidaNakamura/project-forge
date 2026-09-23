extends Control

## The HUD's furniture: plates, the action gauge, the status lamp.
##
## The labels on the HUD carry the words (and the tests read them); this layer
## draws what sits behind and beside them, so the numbers read as an
## instrument panel instead of text dropped on the paint. Redrawn only when
## the HUD tells it something changed.

const PLATE := Color(0.024, 0.035, 0.058, 0.8)
const PLATE_EDGE := Color(0.22, 0.27, 0.35, 0.95)
const ACCENT := Color(0.95, 0.66, 0.23)
const DIM := Color(0.45, 0.52, 0.60)
const SEGMENT_OFF := Color(0.09, 0.12, 0.17)
const SEGMENT_W := 7.0
const SEGMENT_H := 5.0
const SEGMENT_GAP := 2.0

var hud: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = get_parent()


func _draw() -> void:
	if hud == null or not "action_budget" in hud:
		return
	var font := get_theme_default_font()
	_draw_status(font)
	_draw_duties(font)
	_draw_lower_band(font)


## Top left: the shift's clock as a segmented gauge, and the status lamp.
func _draw_status(font: Font) -> void:
	var budget: int = maxi(int(hud.action_budget), 1)
	var spent: int = clampi(int(hud.action_count), 0, budget)
	var state_label: Label = hud.state_label
	var state_w := 0.0
	if state_label != null:
		state_w = font.get_string_size(state_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var gauge_w := budget * (SEGMENT_W + SEGMENT_GAP) - SEGMENT_GAP
	var label_w := font.get_string_size("ACTIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var count_text := "%d/%d" % [spent, budget]
	var row1_w := label_w + 6.0 + gauge_w + 6.0 + font.get_string_size(count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var width := maxf(row1_w, state_w + 10.0) + 18.0
	var plate := Rect2(6, 6, width, 34)
	_plate(plate, true)

	var x := plate.position.x + 9.0
	var baseline := plate.position.y + 12.0
	draw_string(font, Vector2(x, baseline), "ACTIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	x += label_w + 6.0
	var lamp: Color = hud.state_color() if hud.has_method("state_color") else ACCENT
	# Spent time takes the status colour: amber on a routine night, red once
	# the shift has been locked down around you.
	var fill := ACCENT if lamp.is_equal_approx(Color(0.55, 0.85, 0.62)) else lamp
	for i in budget:
		var seg := Rect2(x + i * (SEGMENT_W + SEGMENT_GAP), baseline - 7.0, SEGMENT_W, SEGMENT_H)
		if i < spent:
			draw_rect(seg, fill)
		else:
			draw_rect(seg, SEGMENT_OFF)
			draw_rect(seg, Color(DIM, 0.55), false, 1.0)
	x += gauge_w + 6.0
	draw_string(font, Vector2(x, baseline), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
		Color(0.82, 0.87, 0.91))
	# The status lamp beside the state line.
	draw_rect(Rect2(plate.position.x + 9.0, plate.position.y + 20.0, 4, 4), lamp)


## Top right: the duties, as a checklist on its own plate.
func _draw_duties(font: Font) -> void:
	var label: Label = hud.duty_label
	if label == null or label.text.is_empty():
		return
	var lines := label.text.split("\n")
	var widest := 0.0
	for line in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
	var height := lines.size() * 12.0 + 8.0
	_plate(Rect2(634.0 - widest - 14.0, 6, widest + 14.0, height), false)


## Bottom: the key prompt chip and the fading sound caption.
func _draw_lower_band(font: Font) -> void:
	if bool(hud.lower_band_hidden):
		return
	var hint: Label = hud.target_hint
	if hint != null and not hint.text.is_empty():
		var w := font.get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		_plate(Rect2(320.0 - w / 2.0, 314.0, w, 17.0), false)


func _plate(rect: Rect2, accent: bool) -> void:
	draw_rect(rect, PLATE)
	draw_rect(rect, PLATE_EDGE, false, 1.0)
	if accent:
		draw_rect(Rect2(rect.position.x, rect.position.y, 2.0, rect.size.y), ACCENT)
