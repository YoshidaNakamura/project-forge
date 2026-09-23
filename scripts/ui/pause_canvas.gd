extends Control

## The pause menu's instruments and keycaps.
##
## Volumes read as the same ten-segment gauge the HUD uses for the shift's
## actions; text size is three steps, so it is three chips - a bar at its
## lowest step used to look empty, as if broken. The controls list is drawn
## as keycaps beside what they do. The menu's rows, labels and adjust logic
## are untouched; this layer paints behind them.

const INK := Color(0.878, 0.902, 0.929)
const DIM := Color(0.50, 0.57, 0.64)
const FAINT := Color(0.30, 0.36, 0.44)
const AMBER := Color(0.95, 0.72, 0.36)
const WARN := Color(0.87, 0.52, 0.32)
const STEEL := Color(0.52, 0.62, 0.72)
const PICK_FILL := Color(0.14, 0.11, 0.07)
const SEG_OFF := Color(0.08, 0.10, 0.14)
const CAP_FILL := Color(0.09, 0.11, 0.15)
const CAP_EDGE := Color(0.40, 0.46, 0.55)
const CAP_SHADOW := Color(0.02, 0.03, 0.05)

const METER_X := 156.0
const METER_W := 210.0
const SEGMENTS := 10
const ROW_H := 22.0

## What the keys do, as keycap rows. Mirrors the Controls label's words.
const KEY_ROWS := [
	[[["W", "A", "S", "D"], "move"], [["E"], "interact"], [["B"], "case board"]],
	[[["L"], "shift log"], [["ENTER"], "confirm"], [["ESC"], "close or pause"]],
]
const FOOT := [[["ESC"], "resume shift", false], [["R"], "new game  - erases your record", true]]
## Over the title the menu is SETTINGS, and the only way on is back.
const TITLE_FOOT := [[["ESC"], "back", false]]

var menu: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(InputGlyphs.GROUP)
	menu = owner if owner != null else get_parent().get_parent()


func refresh_glyphs() -> void:
	queue_redraw()


func _draw() -> void:
	if menu == null or not "_rows" in menu or menu.settings == null:
		return
	var font := get_theme_default_font()
	var rows_host := get_parent().get_node_or_null("Rows") as Control
	if rows_host != null:
		_draw_rows(font, rows_host.position)
	_draw_keys(font, 280.0, KEY_ROWS)
	_draw_footer(font, 334.0)


func _draw_rows(font: Font, origin: Vector2) -> void:
	var rows: Array = menu._rows
	for index in rows.size():
		var row: Dictionary = rows[index]
		var chosen: bool = int(menu.selected) == index
		var top: float = origin.y + index * ROW_H
		if chosen:
			draw_rect(Rect2(origin.x - 6.0, top + 1.0, METER_X + METER_W + 90.0, ROW_H - 3.0), PICK_FILL)
			draw_rect(Rect2(origin.x - 6.0, top + 1.0, 2.0, ROW_H - 3.0), AMBER)
		var x: float = origin.x + METER_X
		var base: float = top + 14.0
		if String(row.get("kind", "bus")) == "text":
			_draw_steps(font, x, top + 4.0, chosen)
			continue
		if String(row.get("kind", "bus")) == "display":
			# FILL and CRISP are both full screen: CRISP in whole pixels.
			_draw_chips(font, x, top + 4.0, chosen, ["WINDOW", "FILL", "CRISP"],
				maxi(0, menu.settings.DISPLAY_MODES.find(menu.settings.display_mode())))
			continue
		if String(row.get("kind", "bus")) == "camera":
			_draw_chips(font, x, top + 4.0, chosen, ["MOVING", "STEADY"],
				1 if menu.settings.steady_camera() else 0)
			continue
		var value: float = menu.settings.volume(String(row["bus"]))
		var lit := int(round(value * SEGMENTS))
		var seg_w := (METER_W - (SEGMENTS - 1) * 2.0) / SEGMENTS
		for i in SEGMENTS:
			var seg := Rect2(x + i * (seg_w + 2.0), top + 7.0, seg_w, 7.0)
			if i < lit:
				draw_rect(seg, AMBER if chosen else STEEL)
			else:
				draw_rect(seg, SEG_OFF)
				draw_rect(seg, Color(FAINT, 0.6), false, 1.0)
		var label := "OFF" if lit == 0 else "%d%%" % int(round(value * 100.0))
		draw_string(font, Vector2(x + METER_W + 12.0, base), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK if chosen else DIM)


func _draw_steps(font: Font, x: float, top: float, chosen: bool) -> void:
	var steps: Array = menu.settings.TEXT_SCALES
	var current: float = menu.settings.text_scale()
	var labels: Array = []
	var active := 0
	for i in steps.size():
		labels.append("%d%%" % int(round(float(steps[i]) * 100.0)))
		if is_equal_approx(float(steps[i]), current):
			active = i
	_draw_chips(font, x, top, chosen, labels, active)


## A row of mutually exclusive choices as chips, the active one lit.
func _draw_chips(font: Font, x: float, top: float, chosen: bool, labels: Array, active: int) -> void:
	var chip_w := (METER_W - (labels.size() - 1) * 6.0) / labels.size()
	for i in labels.size():
		var on := i == active
		var chip := Rect2(x + i * (chip_w + 6.0), top, chip_w, 14.0)
		if on:
			draw_rect(chip, AMBER if chosen else STEEL)
		else:
			draw_rect(chip, SEG_OFF)
			draw_rect(chip, Color(FAINT, 0.8), false, 1.0)
		draw_string(font, Vector2(chip.position.x, chip.position.y + 11.0), String(labels[i]),
			HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 12,
			Color(0.07, 0.06, 0.05) if on else DIM)


func _draw_keys(font: Font, y: float, rows: Array) -> void:
	for line in rows:
		var width := 0.0
		for item in line:
			width += _pair_width(font, item[0], item[1]) + 22.0
		width -= 22.0
		var x := (size.x - width) / 2.0
		for item in line:
			x = _pair(font, x, y, item[0], item[1], DIM) + 22.0
		y += 24.0


func _draw_footer(font: Font, y: float) -> void:
	var foot: Array = TITLE_FOOT if bool(menu.get("from_title")) else FOOT
	var width := 0.0
	for item in foot:
		width += _pair_width(font, item[0], item[1]) + 34.0
	width -= 34.0
	var x := (size.x - width) / 2.0
	for item in foot:
		x = _pair(font, x, y, item[0], item[1], WARN if bool(item[2]) else AMBER) + 34.0


func _pair_width(font: Font, keys: Array, action: String) -> float:
	var w := 0.0
	for key in InputGlyphs.keys(keys):
		w += _cap_width(font, String(key)) + 3.0
	return w + 5.0 + font.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x


func _pair(font: Font, x: float, y: float, keys: Array, action: String, tint: Color) -> float:
	for key in InputGlyphs.keys(keys):
		x = _cap(font, x, y, String(key)) + 3.0
	x += 5.0
	draw_string(font, Vector2(x, y + 10.0), action, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
	return x + font.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x


func _cap_width(font: Font, key: String) -> float:
	return maxf(14.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8.0)


## A keycap: a raised face with a darker lip, the key's name on it.
func _cap(font: Font, x: float, y: float, key: String) -> float:
	var w := _cap_width(font, key)
	draw_rect(Rect2(x, y + 1.0, w, 14.0), CAP_SHADOW)
	draw_rect(Rect2(x, y - 1.0, w, 14.0), CAP_FILL)
	draw_rect(Rect2(x, y - 1.0, w, 14.0), CAP_EDGE, false, 1.0)
	draw_string(font, Vector2(x, y + 9.0), key, HORIZONTAL_ALIGNMENT_CENTER, w, 12, INK)
	return x + w
