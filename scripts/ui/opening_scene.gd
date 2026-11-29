extends Control

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const UiFrame := preload("res://scripts/ui/ui_frame.gd")

signal finished
signal line_shown(index: int)

const LINE_SECONDS := 4.0

const BOX_LEFT := 12.0
const BOX_RIGHT := 628.0
const BOX_BOTTOM := 354.0
const BOX_HEIGHT := 108.0
const BODY_LEFT := 26.0
const BODY_TOP := 10.0
const LINE_GAP := 4.0
const SKIP_KEYS_SIZE := 12

const BRIGHT := UiPalette.INK
const DIMMER := UiPalette.DIM
const SKIP_INK := UiPalette.DIM

var _text_scale := 1.0

var text_scale: float:
	get:
		return _text_scale
	set(value):
		_text_scale = value
		if _band != null:
			_layout_band()
			_apply_line_texts()

var _lines: Array[String] = []
var _clock := 0.0
var _highest_shown := -1
var _over := false
var _finished_sent := false

var _band: Control
var _backdrop: NinePatchRect
var _line_labels: Array[Label] = []
var _skip_keys: Control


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
	_catch_up_lines()
	if _lines.is_empty():
		_finish()
		return
	if is_inside_tree():
		_build_nodes()
		visible = true
		_apply_line_texts()
		grab_focus()
	set_process(true)


func total_seconds() -> float:
	return LINE_SECONDS * float(_lines.size())


func step(delta: float) -> void:
	if _over:
		return
	_clock += delta
	_catch_up_lines()
	if _clock >= total_seconds():
		_finish()


func skip() -> void:
	if _over:
		return
	_finish()


func is_over() -> bool:
	return _over


func skip_hint_text() -> String:
	return InputGlyphs.line("ENTER skip")


func _process(delta: float) -> void:
	step(delta)


func _catch_up_lines() -> void:
	if _lines.is_empty():
		return
	if _highest_shown < 0 and _lines.size() > 0:
		_show_line(0)
	while _highest_shown + 1 < _lines.size() \
			and _clock >= float(_highest_shown + 1) * LINE_SECONDS:
		_show_line(_highest_shown + 1)


func _show_line(index: int) -> void:
	if index < 0 or index >= _lines.size():
		return
	if index <= _highest_shown:
		return
	_highest_shown = index
	line_shown.emit(index)
	_apply_line_texts()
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

	for i in 3:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_line_labels.append(label)
		_band.add_child(label)

	_skip_keys = Control.new()
	_skip_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_keys.draw.connect(_draw_skip_keys)
	_band.add_child(_skip_keys)

	_layout_band()
	add_to_group(InputGlyphs.GROUP)


func _layout_band() -> void:
	if _band == null:
		return
	var line_h := 12.0 * _text_scale
	var line_count := maxi(_lines.size(), _highest_shown + 1)
	var height := BODY_TOP + float(line_count) * (line_h + LINE_GAP) + 22.0
	height = clampf(height, BOX_HEIGHT, 200.0)
	var top := BOX_BOTTOM - height
	_band.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_band.position = Vector2.ZERO
	_band.size = Vector2(640, 360)
	_backdrop.position = Vector2(BOX_LEFT, top)
	_backdrop.size = Vector2(BOX_RIGHT - BOX_LEFT, height)
	var y := top + BODY_TOP
	for i in _line_labels.size():
		var label: Label = _line_labels[i]
		label.position = Vector2(BODY_LEFT, y)
		label.size = Vector2(BOX_RIGHT - BODY_LEFT - 12.0, line_h + 2.0)
		label.add_theme_font_size_override("font_size", roundi(line_h))
		y += line_h + LINE_GAP
	var font := get_theme_default_font()
	var skip := skip_hint_text()
	var skip_w := ceilf(KeyHintRow.line_width(font, skip, SKIP_KEYS_SIZE))
	var skip_h := 14.0
	_skip_keys.position = Vector2(BOX_RIGHT - skip_w - 8.0, top + height - skip_h - 6.0)
	_skip_keys.size = Vector2(skip_w, skip_h)


func _apply_line_texts() -> void:
	if _line_labels.is_empty() or _band == null:
		return
	for i in _line_labels.size():
		var label: Label = _line_labels[i]
		if i > _highest_shown or i >= _lines.size():
			label.text = ""
			label.visible = false
			continue
		label.text = _lines[i]
		label.visible = not _lines[i].is_empty()
		var bright := i == _highest_shown
		label.add_theme_color_override("font_color", BRIGHT if bright else DIMMER)
	if _skip_keys != null:
		_skip_keys.queue_redraw()
	_layout_band()


func _draw_skip_keys() -> void:
	if _over or _skip_keys == null:
		return
	var font := get_theme_default_font()
	KeyHintRow.draw_line_of_keys(
		_skip_keys, font, skip_hint_text(),
		Rect2(Vector2.ZERO, _skip_keys.size), SKIP_KEYS_SIZE, SKIP_INK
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
		_layout_band()