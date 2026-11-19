extends CanvasLayer

## The first question a first launch asks: which language.
##
## Shown before the title when no language is saved and more than English is
## on offer (docs/i18n-plan.md). Each language is written in itself, the
## system's own is chosen first, and keys, a pad or the mouse choose - the
## same plate-and-marker rows the title's menu draws, on the house frame.
## Moving the cursor previews the language on the screen's own words, so a
## player who cannot read English can still read the question.

signal chosen(code: String)

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

const HEADING := "LANGUAGE"  # i18n
const HINT := "UP/DOWN choose · ENTER confirm"  # i18n
## On the web the game runs in a frame on itch: the "Run game" click lands
## on the page, and the keys reach the game only after a click inside it
## (teardown 85, fault 3; oss backlog item 2). A first visit's first screen
## says so, under the panel; off the web the line is not there.
const WEB_NOTE := "Keys do nothing? Click inside the game once."  # i18n
## After the focus click is spent, the mouse needs a separate click to confirm.
const WEB_CLICK_AGAIN := "Click a language, then click it again to confirm."  # i18n
## On a phone or tablet that advice is wrong (Craft Anything study 10/11: at
## 390 px the game is 390x219 and nothing handles touch). The line gives way
## to the itch page's own two sentences, word for word.
const PHONE_NOTE := "Play on a computer - phones and tablets aren't supported."  # i18n
const PHONE_LINK := "On a phone? Send yourself the link to open on your computer."  # i18n
const NIGHT := Color(0.02, 0.03, 0.05, 1.0)

## Whether this is the web build (tests set it).
var on_web := OS.has_feature("web")
## Whether it runs in a phone's or tablet's browser (tests set it).
var on_phone: bool = phone_web()
var _web_note: Label


## A phone or tablet browser: the touch platforms' tags, a coarse pointer
## (touch is the main input), or a narrow screen. Never off the web.
static func phone_web() -> bool:
	if not OS.has_feature("web"):
		return false
	if OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	var hint: Variant = JavaScriptBridge.eval(
		"window.matchMedia('(pointer: coarse)').matches || Math.min(screen.width, screen.height) < 600", true)
	return phone_answer(hint)


## JavaScriptBridge.eval gives a JS boolean back as an int, not a bool.
static func phone_answer(hint: Variant) -> bool:
	return SettingsService.js_true(hint)


## The line under the panel: the click advice, or on a phone the page's words.
func _note_words() -> String:
	if on_phone:
		return "%s %s" % [tr(PHONE_NOTE), tr(PHONE_LINK)]
	if on_web and _web_first_left_press_was_swallowed:
		return tr(WEB_CLICK_AGAIN)
	return tr(WEB_NOTE)
const FOCUS_FILL := Color(0.10, 0.12, 0.16, 0.92)
const PANEL_W := 240.0
const ROW_H := 20.0
## Heading above the rows, the key hint below them.
const HEAD_ROOM := 44.0
const FOOT_ROOM := 34.0

## {code, name} each, in the order offered.
var languages: Array = []
var selected := 0

var _root: Control
var _frame: NinePatchRect
var _heading: Label
var _hint: Label
var _rows: Control
## On the web, leave the first left press to keyboard-focus alone.
var _web_first_left_press_pending: bool = true
## A real key or pad press proves the game already has the keyboard.
var _keyboard_has_been_used: bool = false
## The focus click was swallowed on web, so later key presses must keep the mouse instruction.
var _web_first_left_press_was_swallowed: bool = false


func _ready() -> void:
	layer = 27
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_layout()


## The languages to offer and the one to start on (its code; the first
## when it is not among them).
func configure(offered: Array, preselect: String) -> void:
	languages = offered.duplicate(true)
	selected = 0
	for i in languages.size():
		if String(languages[i].get("code", "")) == preselect:
			selected = i
	_preview()
	_layout()


func current_code() -> String:
	if languages.is_empty():
		return ""
	return String(languages[clampi(selected, 0, languages.size() - 1)].get("code", ""))


func move(step: int) -> void:
	if languages.is_empty():
		return
	selected = wrapi(selected + step, 0, languages.size())
	UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
	_preview()


func select(index: int) -> void:
	if index < 0 or index >= languages.size() or index == selected:
		return
	selected = index
	UiMotion.cue(self, "res://assets/audio/board_tick.wav", -12.0)
	_preview()


func confirm() -> void:
	var code := current_code()
	if code.is_empty():
		return
	chosen.emit(code)


## The panel's rect: centred, as tall as its rows.
func panel_rect() -> Rect2:
	var height := HEAD_ROOM + maxf(1.0, float(languages.size())) * ROW_H + FOOT_ROOM
	return Rect2(floorf((640.0 - PANEL_W) / 2.0), floorf((360.0 - height) / 2.0), PANEL_W, height)


## The row under a point in the layer's coordinates, or -1.
func row_at(point: Vector2) -> int:
	var panel := panel_rect()
	for i in languages.size():
		if _row_rect(panel, i).has_point(point):
			return i
	return -1


func _row_rect(panel: Rect2, index: int) -> Rect2:
	return Rect2(panel.position.x + 16.0, panel.position.y + HEAD_ROOM + index * ROW_H,
		panel.size.x - 32.0, ROW_H - 3.0)


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse != null:
		# A click selects a row; a click on the row already chosen confirms
		# it. Hover moves nothing. On the web the first left press only gives
		# the game the keyboard and changes nothing, unless a key or pad press
		# came first (first-minute look at build 84, 18/11; before that QA
		# 21/10: one click used to choose at once whatever lay under the pointer).
		var click := mouse as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			if on_web and not _keyboard_has_been_used and _web_first_left_press_pending:
				_web_first_left_press_pending = false
				_web_first_left_press_was_swallowed = true
				if _web_note != null:
					_web_note.text = _note_words()
				_mark_handled()
				return
			var row := row_at(mouse.position)
			if row >= 0 and row == selected:
				confirm()
			elif row >= 0:
				select(row)
		_mark_handled()
		return

	# A key or pad press that reaches the picker shows the game already has the keyboard, so a first click after it is meant.
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed:
		_keyboard_has_been_used = true
	else:
		var pad_event := event as InputEventJoypadButton
		if pad_event != null and pad_event.pressed:
			_keyboard_has_been_used = true

	if event.is_action_pressed("ui_up"):
		_keyboard_has_been_used = true
		move(-1)
	elif event.is_action_pressed("ui_down"):
		_keyboard_has_been_used = true
		move(1)
	elif event.is_action_pressed("ui_accept"):
		_keyboard_has_been_used = true
		confirm()
	elif not (event is InputEventKey or event is InputEventJoypadButton):
		return
	# Nothing under the picker is waiting for a key: it all waits on this.
	_mark_handled()


## The highlighted language on the screen's own words, at once.
func _preview() -> void:
	var code := current_code()
	if not code.is_empty():
		TranslationServer.set_locale(code)
	if _heading != null:
		_heading.text = tr(HEADING)
	if _hint != null:
		_hint.text = tr(HINT)
	if _web_note != null:
		_web_note.text = _note_words()
	if _rows != null:
		_rows.queue_redraw()


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = NIGHT
	shade.size = Vector2(640, 360)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	_frame = NinePatchRect.new()
	_frame.name = "Frame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiFrame.apply(_frame)
	_root.add_child(_frame)
	_heading = Label.new()
	_heading.name = "Heading"
	_heading.text = tr(HEADING)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.add_theme_font_size_override("font_size", 12)
	_heading.add_theme_color_override("font_color", UiPalette.HEAD)
	if ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		_heading.add_theme_font_override("font", load("res://assets/fonts/forge_pixel_wide.tres"))
	_root.add_child(_heading)
	_rows = Rows.new()
	_rows.name = "Rows"
	_rows.picker = self
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_rows)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.text = tr(HINT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", UiPalette.DIM)
	_root.add_child(_hint)
	var keys := KeyHintRow.new()
	keys.name = "HintKeys"
	keys.source_path = NodePath("../Hint")
	_root.add_child(keys)
	_web_note = Label.new()
	_web_note.name = "WebNote"
	_web_note.text = _note_words()
	_web_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_web_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_web_note.add_theme_font_size_override("font_size", 12)
	_web_note.add_theme_color_override("font_color", UiPalette.DIM)
	_web_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_web_note)


func _layout() -> void:
	if _frame == null:
		return
	var panel := panel_rect()
	_frame.position = panel.position
	_frame.size = panel.size
	_heading.position = Vector2(panel.position.x, panel.position.y + 16.0)
	_heading.size = Vector2(panel.size.x, 16.0)
	_hint.position = Vector2(panel.position.x, panel.end.y - 26.0)
	_hint.size = Vector2(panel.size.x, 16.0)
	if _web_note != null:
		_web_note.visible = on_web
		_web_note.position = Vector2(40.0, minf(panel.end.y + 10.0, 360.0 - 36.0))
		_web_note.size = Vector2(560.0, 32.0)
	_rows.queue_redraw()


func _mark_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


## The rows, drawn as the title's menu draws its own: plain words, the
## focused one near-white on a plate with its marker at the left.
class Rows extends Control:
	var picker: Node

	func _draw() -> void:
		if picker == null:
			return
		var font := get_theme_default_font()
		var panel: Rect2 = picker.panel_rect()
		for i in picker.languages.size():
			var rect: Rect2 = picker._row_rect(panel, i)
			var chosen: bool = int(picker.selected) == i
			if chosen:
				draw_rect(rect, picker.FOCUS_FILL)
				draw_rect(Rect2(rect.position, Vector2(UiPalette.FOCUS_MARKER, rect.size.y)), UiPalette.FOCUS)
			draw_string(font, Vector2(rect.position.x, floorf(rect.position.y + rect.size.y * 0.74)),
				String(picker.languages[i].get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12,
				UiPalette.FOCUS if chosen else UiPalette.DIM)
