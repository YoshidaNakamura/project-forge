extends Control

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const UiFrame := preload("res://scripts/ui/ui_frame.gd")

signal finished
signal line_shown(index: int)

const LINE_SECONDS := 4.0
const WORDS_PER_SECOND := 1.5

## The whole room, in screen px. The box stays inside this rect.
const SCREEN := Rect2(0, 0, 640, 360)
const SCREEN_MARGIN := 2.0
const PAD_X := 10.0
const PAD_Y := 6.0
const LINE_GAP := 4.0
const SKIP_GAP := 4.0
const SKIP_KEYS_SIZE := 12
const SKIP_HINT := "ENTER skip"  # i18n
## How far the first-step point must stay outside the box.
const POINT_PAD := 4.0

const BRIGHT := UiPalette.INK
const DIMMER := UiPalette.DIM
const SKIP_INK := UiPalette.DIM

var _text_scale := 1.0

var text_scale: float:
	get:
		return _text_scale
	set(value):
		_text_scale = value
		_relayout()

## Main sets this to the rects and the point the box must keep clear of.
## Returns {rects: Array[Rect2], point: Vector2, focus: Vector2}.
## point is the first step on screen (INF if none). focus is the player's
## centre, used only to pick the side away from them. Empty when unset.
var clear_of: Callable = Callable()

var _lines: Array[String] = []
var _clock := 0.0
var _highest_shown := -1
var _over := false
var _finished_sent := false
var _skipped := false
var _placed := false

var _band: Control
var _backdrop: NinePatchRect
var _line_labels: Array[Label] = []
var _skip_keys: Control

var _box := Rect2()
var _line_rects: Array[Rect2] = []
var _skip := Rect2()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	z_index = 40
	_build_nodes()
	visible = false


func present(lines: Array[String]) -> void:
	_lines = lines.duplicate()
	_clock = 0.0
	_highest_shown = -1
	_over = false
	_finished_sent = false
	_skipped = false
	_placed = false
	_box = Rect2()
	_line_rects.clear()
	_skip = Rect2()
	if is_inside_tree():
		_build_nodes()
	_catch_up_lines()
	if _lines.is_empty():
		_finish()
		return
	set_process(true)
	_relayout()
	if is_inside_tree():
		visible = true
		grab_focus()


func total_seconds() -> float:
	var total := 0.0
	for line in _lines:
		total += _hold_seconds(line)
	return total


func step(delta: float) -> void:
	if is_inside_tree():
		_build_nodes()
	if _lines.is_empty():
		return
	if not _over:
		_clock += delta
		_catch_up_lines()
	_relayout()
	if not _over and _clock >= total_seconds():
		_finish()


func skip() -> void:
	if _over:
		return
	_skipped = true
	_finish()


func is_over() -> bool:
	return _over


func ended_by_skip() -> bool:
	return _skipped


func highest_line() -> int:
	return _highest_shown


func skip_hint_text() -> String:
	return InputGlyphs.line(tr(SKIP_HINT))


func skip_font_size() -> int:
	return roundi(float(SKIP_KEYS_SIZE) * _text_scale)


func box_rect() -> Rect2:
	if _lines.is_empty() or _highest_shown < 0 or _over:
		return Rect2()
	return _box


func line_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _lines.is_empty() or _highest_shown < 0 or _over:
		return out
	var index: int = 0
	while index < _line_rects.size():
		out.append(_line_rects[index])
		index += 1
	return out


func skip_rect() -> Rect2:
	if _lines.is_empty() or _highest_shown < 0 or _over:
		return Rect2()
	return _skip


func _process(delta: float) -> void:
	step(delta)


func _hold_seconds(line: String) -> float:
	var words := line.split(" ", false).size()
	return maxf(LINE_SECONDS, float(words) / WORDS_PER_SECOND)


func _line_starts_at(index: int) -> float:
	var starts := 0.0
	for i in index:
		if i < _lines.size():
			starts += _hold_seconds(_lines[i])
	return starts


func _catch_up_lines() -> void:
	if _lines.is_empty():
		return
	var index := _highest_shown + 1
	while index < _lines.size() and _clock >= _line_starts_at(index):
		_show_line(index)
		index += 1


func _show_line(index: int) -> void:
	if index < 0 or index >= _lines.size():
		return
	if index <= _highest_shown:
		return
	_highest_shown = index
	line_shown.emit(index)
	_relayout()
	if _band != null and is_inside_tree() and not UiMotion.steady:
		var label: Label = _line_labels[index] if index < _line_labels.size() else null
		if label != null:
			UiMotion.pop(label)


func _finish() -> void:
	if _over:
		return
	_over = true
	set_process(false)
	if not _finished_sent:
		_finished_sent = true
		finished.emit()


func _build_nodes() -> void:
	if _band != null:
		return
	_band = Control.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_band)

	_backdrop = NinePatchRect.new()
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiFrame.apply(_backdrop)
	_band.add_child(_backdrop)

	_skip_keys = Control.new()
	_skip_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_keys.draw.connect(_draw_skip_keys)
	_band.add_child(_skip_keys)

	_ensure_labels(3)
	_band.position = Vector2.ZERO
	_band.size = SCREEN.size
	add_to_group(InputGlyphs.GROUP)


func _ensure_labels(count: int) -> void:
	while _line_labels.size() < count:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = true
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_line_labels.append(label)
		if _skip_keys != null:
			_band.add_child(label)
			_band.move_child(_skip_keys, _band.get_child_count() - 1)
		else:
			_band.add_child(label)


func _font() -> Font:
	var project_theme: Theme = ThemeDB.get_project_theme()
	if project_theme != null and project_theme.default_font != null:
		return project_theme.default_font
	return ThemeDB.fallback_font


func _text_width(font: Font, text: String, font_size: int) -> float:
	if font == null or text.is_empty() or font_size <= 0:
		return 0.0
	return ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)


func _read_clearance() -> Dictionary:
	var data := {"rects": [], "point": Vector2.INF, "focus": Vector2.INF}
	if not clear_of.is_valid():
		return data
	var result: Variant = clear_of.call()
	if result is Dictionary:
		return result
	return data


func _blocked_rects(data: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var raw: Variant = data.get("rects", [])
	if raw is Array:
		var items: Array = raw
		for item in items:
			if item is Rect2:
				var rect: Rect2 = item
				if rect.has_area():
					out.append(rect)
	return out


func _vector_field(data: Dictionary, key: String) -> Vector2:
	var raw: Variant = data.get(key, Vector2.INF)
	if raw is Vector2:
		return raw
	return Vector2.INF


func _relayout() -> void:
	if _lines.is_empty() or _highest_shown < 0:
		_box = Rect2()
		_line_rects.clear()
		_skip = Rect2()
		return
	var measured := _measure()
	var box_size := Vector2(float(measured["width"]), float(measured["height"]))
	if box_size.x <= 0.0 or box_size.y <= 0.0:
		_box = Rect2()
		_line_rects.clear()
		_skip = Rect2()
		return
	var data := _read_clearance()
	var blocked := _blocked_rects(data)
	var point := _vector_field(data, "point")
	var focus := _vector_field(data, "focus")
	var kept := _kept_rect(box_size, blocked, point)
	if kept.has_area():
		_box = kept
	else:
		var found := _search_box(box_size, blocked, point, focus)
		if found.has_area():
			_box = found
		else:
			_box = _fallback_box(box_size)
		_placed = true
	_box = _whole_rect(_box)
	_apply_measured(measured)
	_apply_line_texts()


func _measure() -> Dictionary:
	var font_size := skip_font_size()
	var font := _font()
	var count := mini(_highest_shown + 1, _lines.size())
	var widths: Array[float] = []
	var max_line := 0.0
	for i in count:
		var width := _text_width(font, _lines[i], font_size)
		widths.append(width)
		max_line = maxf(max_line, width)
	var skip_w := 0.0
	if font != null:
		skip_w = ceilf(KeyHintRow.line_width(font, skip_hint_text(), font_size))
	var skip_h := float(maxi(font_size, 1))
	var line_h := float(maxi(font_size, 1))
	var inner_w := maxf(max_line, skip_w)
	var text_h := 0.0
	if count > 0:
		text_h = float(count) * line_h + float(maxi(count - 1, 0)) * LINE_GAP
	var pad_x := PAD_X
	var pad_y := PAD_Y
	var body_h := text_h + SKIP_GAP + skip_h
	if inner_w + pad_x * 2.0 > SCREEN.size.x:
		pad_x = maxf(0.0, floorf((SCREEN.size.x - inner_w) * 0.5))
	if body_h + pad_y * 2.0 > SCREEN.size.y:
		pad_y = maxf(0.0, floorf((SCREEN.size.y - body_h) * 0.5))
	var width := inner_w + pad_x * 2.0
	var height := pad_y + body_h + pad_y
	return {
		"width": width,
		"height": height,
		"widths": widths,
		"line_h": line_h,
		"skip_w": skip_w,
		"skip_h": skip_h,
		"pad_x": pad_x,
		"pad_y": pad_y,
		"count": count,
		"font_size": font_size,
	}


func _apply_measured(measured: Dictionary) -> void:
	var count := int(measured["count"])
	var pad_x := float(measured["pad_x"])
	var pad_y := float(measured["pad_y"])
	var line_h := float(measured["line_h"])
	var widths: Array = measured["widths"]
	_line_rects.clear()
	var y := _box.position.y + pad_y
	for i in count:
		var width: float = float(widths[i]) if i < widths.size() else 0.0
		var rect: Rect2 = _whole_rect(Rect2(_box.position.x + pad_x, y, width, line_h))
		_line_rects.append(rect)
		y += line_h
		if i + 1 < count:
			y += LINE_GAP
	var skip_w := float(measured["skip_w"])
	var skip_h := float(measured["skip_h"])
	var skip_pos: Vector2 = Vector2(
		_box.end.x - pad_x - skip_w,
		_box.end.y - pad_y - skip_h)
	_skip = _whole_rect(Rect2(skip_pos, Vector2(skip_w, skip_h)))
	if _band == null or _backdrop == null or _skip_keys == null:
		return
	_ensure_labels(maxi(count, 3))
	_band.position = Vector2.ZERO
	_band.size = SCREEN.size
	_backdrop.position = _box.position
	_backdrop.size = _box.size
	for i in _line_labels.size():
		var label := _line_labels[i]
		if i < _line_rects.size():
			label.position = _line_rects[i].position
			label.size = _line_rects[i].size
		else:
			label.position = Vector2.ZERO
			label.size = Vector2.ZERO
		label.add_theme_font_size_override("font_size", int(measured["font_size"]))
	_skip_keys.position = _skip.position
	_skip_keys.size = _skip.size
	_skip_keys.queue_redraw()


func _whole_rect(rect: Rect2) -> Rect2:
	var origin: Vector2 = rect.position.round()
	var extent: Vector2 = rect.size.round()
	return Rect2(origin, extent)


func _apply_line_texts() -> void:
	if _line_labels.is_empty() or _band == null:
		return
	var font := _font()
	for i in _line_labels.size():
		var label: Label = _line_labels[i]
		if font != null:
			label.add_theme_font_override("font", font)
		if i > _highest_shown or i >= _lines.size():
			label.text = ""
			label.visible = false
			continue
		label.text = _lines[i]
		label.visible = true
		var bright := i == _highest_shown
		label.add_theme_color_override("font_color", BRIGHT if bright else DIMMER)


func _box_ok(rect: Rect2, blocked: Array[Rect2], point: Vector2) -> bool:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return false
	if not SCREEN.encloses(rect):
		return false
	for blocked_rect in blocked:
		if blocked_rect.has_area() and rect.intersects(blocked_rect):
			return false
	if point.is_finite() and SCREEN.has_point(point) and rect.grow(POINT_PAD).has_point(point):
		return false
	return true


func _kept_rect(box_size: Vector2, blocked: Array[Rect2], point: Vector2) -> Rect2:
	if not _placed or not _box.has_area():
		return Rect2()
	var anchors: Array[Vector2] = [
		_box.position,
		Vector2(_box.position.x, _box.end.y - box_size.y),
		Vector2(_box.end.x - box_size.x, _box.end.y - box_size.y),
		Vector2(_box.end.x - box_size.x, _box.position.y),
		_box.get_center() - box_size * 0.5,
	]
	for anchor in anchors:
		var rect := Rect2(anchor, box_size)
		if _box_ok(rect, blocked, point):
			return rect
	return Rect2()


func _search_box(box_size: Vector2, blocked: Array[Rect2], point: Vector2, focus: Vector2) -> Rect2:
	var margin := SCREEN_MARGIN
	var left := SCREEN.position.x + margin
	var right := SCREEN.end.x - margin - box_size.x
	var bottom := SCREEN.end.y - margin - box_size.y
	if right < left:
		left = SCREEN.position.x
		right = SCREEN.position.x
	if bottom < SCREEN.position.y:
		bottom = SCREEN.position.y
	var mid_x := SCREEN.position.x + (SCREEN.size.x - box_size.x) * 0.5
	mid_x = clampf(mid_x, left, right)
	var away := right
	if focus.is_finite() and focus.x > SCREEN.get_center().x:
		away = left
	var bottom_spots: Array[Vector2] = [
		Vector2(mid_x, bottom),
		Vector2(left, bottom),
		Vector2(right, bottom),
	]
	for spot in bottom_spots:
		var rect := Rect2(spot, box_size)
		if _box_ok(rect, blocked, point):
			return rect
	var top := _free_top(box_size, blocked, mid_x)
	var top_spots: Array[Vector2] = [
		Vector2(mid_x, top),
		Vector2(away, top),
		Vector2(left, top),
		Vector2(right, top),
	]
	for spot in top_spots:
		var rect := Rect2(spot, box_size)
		if _box_ok(rect, blocked, point):
			return rect
	var mid_y := clampf(SCREEN.position.y + (SCREEN.size.y - box_size.y) * 0.5, SCREEN.position.y, bottom)
	var side_spots: Array[Vector2] = [
		Vector2(away, mid_y),
		Vector2(away, top),
		Vector2(away, bottom),
	]
	for spot in side_spots:
		var rect := Rect2(spot, box_size)
		if _box_ok(rect, blocked, point):
			return rect
	var y := bottom
	while y >= SCREEN.position.y - 0.01:
		var x := away
		var toward := left if away >= right - 0.01 else right
		var x_step := -4.0 if toward < x else 4.0
		if is_zero_approx(x_step):
			x_step = 4.0
		var guard := 0
		while guard < 200:
			var rect := Rect2(Vector2(x, y), box_size)
			if _box_ok(rect, blocked, point):
				return rect
			if (x_step < 0.0 and x <= toward) or (x_step > 0.0 and x >= toward):
				break
			x += x_step
			guard += 1
		y -= 4.0
	return Rect2()


func _free_top(box_size: Vector2, blocked: Array[Rect2], x: float) -> float:
	var y := SCREEN.position.y + SCREEN_MARGIN
	var probe := Rect2(x, SCREEN.position.y, box_size.x, SCREEN.size.y * 0.5)
	for rect in blocked:
		if rect.has_area() and rect.position.y < SCREEN.size.y * 0.5 and rect.intersects(probe):
			y = maxf(y, rect.end.y + POINT_PAD)
	var limit := SCREEN.end.y - SCREEN_MARGIN - box_size.y
	if y > limit:
		return SCREEN.position.y + SCREEN_MARGIN
	return y


func _fallback_box(box_size: Vector2) -> Rect2:
	var pos := Vector2(
		clampf(SCREEN.position.x + SCREEN_MARGIN, SCREEN.position.x, maxf(SCREEN.position.x, SCREEN.end.x - box_size.x)),
		clampf(SCREEN.end.y - SCREEN_MARGIN - box_size.y, SCREEN.position.y, maxf(SCREEN.position.y, SCREEN.end.y - box_size.y)))
	return Rect2(pos, box_size)


func _draw_skip_keys() -> void:
	if _over or _skip_keys == null:
		return
	var font := _font()
	KeyHintRow.draw_line_of_keys(
		_skip_keys, font, skip_hint_text(),
		Rect2(Vector2.ZERO, _skip_keys.size), skip_font_size(), SKIP_INK
	)


func _unhandled_input(event: InputEvent) -> void:
	if _over:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		skip()
		_mark_input_handled()
		return
	if InputMap.has_action("interact") and event.is_action_pressed("interact"):
		skip()
		_mark_input_handled()
		return
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		skip()
		_mark_input_handled()
		return
	if event is InputEventKey or event is InputEventJoypadButton:
		_mark_input_handled()


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func refresh_glyphs() -> void:
	if _skip_keys != null:
		_skip_keys.queue_redraw()
	_relayout()
