extends Control

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")

## The pause menu's instruments and keycaps.
##
## Volumes read as the same ten-segment gauge the HUD uses for the shift's
## actions; text size is three steps, so it is three chips - a bar at its
## lowest step used to look empty, as if broken. The controls list is drawn
## as keycaps beside what they do. The menu's rows, labels and adjust logic
## are untouched; this layer paints behind them.

const INK := UiPalette.INK
const DIM := UiPalette.DIM
const FAINT := UiPalette.FAINT
const AMBER := UiPalette.COST
const WARN := UiPalette.DANGER
const STEEL := Color(0.52, 0.62, 0.72)
const PICK_FILL := Color(0.14, 0.11, 0.07)
## The focused row (studio review, UI-01): near-white with a FOCUS_MARKER
## bar, on a neutral fill - amber is for what spends the shift.
const FOCUS := UiPalette.FOCUS
const FOCUS_FILL := Color(0.10, 0.12, 0.16)
const FOCUS_INK := Color(0.05, 0.06, 0.08)
const SEG_OFF := Color(0.08, 0.10, 0.14)

const METER_X := 156.0
# Ten segments of 19 px with 2-px gaps (studio review round 2, R2-08): at
# 210 they were 19.2 and fell off the pixel grid.
const METER_W := 208.0
const CHIP_GAP := 8.0
const SEGMENTS := 10
const ROW_H := 22.0

## What the keys do, as keycap rows. Mirrors the Controls label's words.
const KEY_ROWS := [
	[[["W", "A", "S", "D"], "move"], [["E"], "interact"], [["B"], "case board"]],  # i18n
	[[["L"], "shift log"], [["ENTER"], "confirm"], [["ESC"], "close or pause"]],  # i18n
]
## The footer (studio review, R2-10): the ways back on the left in the free
## cyan - resume, or the title - and the one that destroys the record alone
## at the right in the danger rust, well clear of them. Armed by a first R,
## it asks for the second and offers the way out.
const FOOT_LEFT := [[["ESC"], "resume shift"], [["Q"], "title"]]  # i18n
const FOOT_RIGHT := [["R"], "new game \u2014 erases your record"]  # i18n
const ARMED_LEFT := [[["ESC"], "keep it"]]  # i18n
const ARMED_RIGHT := [["R"], "again \u2014 erase this record"]  # i18n
## Over the title the menu is SETTINGS, and the only way on is back.
const TITLE_FOOT := [[["ESC"], "back"]]  # i18n
## The same words as Main's. A pad never shows them: a browser would not count
## that press as the player's own action, so the tab would be blocked.
const FORM_KEY := "O open the form"  # i18n
const FORM_BLOCKED := "O no tab opened"  # i18n
const MARGIN := 36.0
## The footer's baseline: the y _draw passes to _draw_footer. The keycaps
## stand one px above it, 14 px tall — the footer row a click answers.
const FOOTER_Y := 334.0
const FOOTER_CAP_H := 14.0
## The controls legend: a framed reference, not live keys - flat caps with a
## faint outline and no lip, the words in the dim ink. Under the eighth row
## (TEXT SIZE) and the row hint.
const LEGEND := Rect2(88, 268, 464, 54)
## The progress code, in the 640x360 frame. The rows' notes are 12 px; a
## line that does not fit drops toward 9, that line only. Both rects stay
## inside PROGRESS_BOX, clear of the title's text, and clear of each other.
## The finished run's code sits on the left of the title: the progress code
## already owns the right, and the two have to stay readable together.
const PROGRESS_CODE_LINE := "PROGRESS CODE: %s"  # i18n
const PROGRESS_HINT := "Stopping here is fine: note it down, then type it into the feedback form on the game's page."  # i18n
const COMPLETION_CODE_LINE := "COMPLETION CODE: %s"  # i18n
const SHIFT_ONE_CODE_LINE := "SHIFT ONE CODE: %s"  # i18n
const COMPLETION_HINT := "Note it down, then type it into the feedback form on the game's page."  # i18n
const PROGRESS_BOX := Rect2(36, 20, 568, 42)
const PROGRESS_CODE_RIGHT := 604.0
const PROGRESS_HINT_X := 36.0
const PROGRESS_NOTE_SIZE := 12
const PROGRESS_MIN_SIZE := 9

var menu: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(InputGlyphs.GROUP)
	menu = owner if owner != null else get_parent().get_parent()


func refresh_glyphs() -> void:
	queue_redraw()


func _draw() -> void:
	var font := _ui_font()
	if font != null:
		_draw_progress(font)
		_draw_completion(font)
	if menu == null or not "_rows" in menu or menu.settings == null:
		return
	if font == null:
		return
	var rows_host := get_parent().get_node_or_null("Rows") as Control
	if rows_host != null:
		_draw_rows(font, rows_host.position)
	_draw_legend(font)
	_draw_footer(font, FOOTER_Y)


func _ui_font() -> Font:
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	return font


func _menu_host() -> Node:
	if menu != null:
		return menu
	if owner != null:
		menu = owner
		return menu
	var parent_node := get_parent()
	if parent_node != null:
		menu = parent_node.get_parent()
	return menu


func _progress_code_text() -> String:
	var host := _menu_host()
	if host == null or not ("progress_code" in host):
		return ""
	return String(host.progress_code)


func _completion_code_text() -> String:
	var host := _menu_host()
	if host == null or not ("completion_code" in host):
		return ""
	return String(host.completion_code)


## The two rectangles as drawn: the code on the title's row, then the note
## under it. [] when no code is set.
func progress_rects() -> Array:
	var font := _ui_font()
	if font == null:
		return []
	var laid := _progress_layout(font)
	if laid.is_empty():
		return []
	return [laid["code_rect"], laid["hint_rect"]]


## The completion line as drawn, in the 640x360 frame. [] when none is drawn.
func completion_rects() -> Array:
	var font := _ui_font()
	if font == null:
		return []
	var laid := _completion_layout(font)
	if laid.is_empty():
		return []
	return [laid["rect"]]


## The completion line as drawn: the translated pattern with the code in it.
## "" when no code is drawn.
func completion_line() -> String:
	var code_text := _completion_code_text()
	if code_text.is_empty():
		return ""
	return _completion_code_pattern() % code_text


## The hint under the code, in the words drawn now. "" when that line is not drawn.
func progress_hint() -> String:
	var font := _ui_font()
	if font == null:
		return ""
	var laid := _progress_layout(font)
	if laid.is_empty():
		return ""
	return String(laid["hint"])


func _draw_progress(font: Font) -> void:
	var laid := _progress_layout(font)
	if laid.is_empty():
		return
	var code_size: int = laid["code_size"]
	var hint_size: int = laid["hint_size"]
	var code_rect: Rect2 = laid["code_rect"]
	var hint_rect: Rect2 = laid["hint_rect"]
	var label: String = laid["label"]
	var code_text: String = laid["code"]
	var suffix: String = laid["suffix"]
	var x := code_rect.position.x
	var baseline := code_rect.position.y + font.get_ascent(code_size)
	draw_string(font, Vector2(x, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, code_size, DIM)
	x += _text_width(font, label, code_size)
	draw_string(font, Vector2(x, baseline), code_text, HORIZONTAL_ALIGNMENT_LEFT, -1, code_size, INK)
	if not suffix.is_empty():
		x += _text_width(font, code_text, code_size)
		draw_string(font, Vector2(x, baseline), suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, code_size, DIM)
	draw_string(font, Vector2(hint_rect.position.x, hint_rect.position.y + font.get_ascent(hint_size)),
		String(laid["hint"]), HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size, DIM)


func _progress_layout(font: Font) -> Dictionary:
	var code_text := _progress_code_text()
	if code_text.is_empty():
		return {}
	var pattern := tr(PROGRESS_CODE_LINE)
	var split := pattern.find("%s")
	var label := pattern if split < 0 else pattern.substr(0, split)
	var suffix := "" if split < 0 else pattern.substr(split + 2)
	# A finished run's code replaces the "stopping here" note: the form wants
	# that code, and the progress code is still on the row beside it.
	var hint := tr(COMPLETION_HINT) if not _completion_code_text().is_empty() else tr(PROGRESS_HINT)
	var title := _title_label()
	var title_top := 26.0
	var title_h := 26.0
	var blocks: Array[Rect2] = []
	if title != null:
		title_top = title.position.y
		title_h = title.size.y
		blocks = _title_blocks(font, title)
	var hint_top := title_top + title_h
	var hint_limit := Rect2(PROGRESS_HINT_X, hint_top, PROGRESS_BOX.end.x - PROGRESS_HINT_X, maxf(0.0, PROGRESS_BOX.end.y - hint_top))
	var hint_size := _fit_line(font, hint, hint_limit.size.x, hint_limit.size.y)
	var hint_rect := Rect2(PROGRESS_HINT_X, hint_top, _text_width(font, hint, hint_size), _text_height(font, hint_size))
	if hint_rect.size.y <= hint_limit.size.y and hint_rect.end.y > PROGRESS_BOX.end.y:
		hint_rect.position.y = PROGRESS_BOX.end.y - hint_rect.size.y
	var limit := PROGRESS_BOX.position.x
	for block in blocks:
		limit = maxf(limit, block.end.x)
	var code_band_h := maxf(0.0, hint_rect.position.y - PROGRESS_BOX.position.y)
	# One pixel clear of the title text, so a shared edge is not an overlap.
	var code_size := _fit_code(font, label, code_text, suffix, maxf(0.0, PROGRESS_CODE_RIGHT - limit - 1.0), code_band_h)
	var code_w := _code_width(font, label, code_text, suffix, code_size)
	var code_h := _text_height(font, code_size)
	var code_y := _row_y(title_top, title_h, code_h, hint_rect.position.y)
	var code_rect := Rect2(PROGRESS_CODE_RIGHT - code_w, code_y, code_w, code_h)
	return {
		"code_rect": code_rect,
		"hint_rect": hint_rect,
		"code_size": code_size,
		"hint_size": hint_size,
		"label": label,
		"code": code_text,
		"suffix": suffix,
		"hint": hint,
	}


## The translated label pattern: shift-one name for FS1 codes, completion name otherwise.
func _completion_code_pattern() -> String:
	var code_text := _completion_code_text()
	if code_text.begins_with("FS1-"):
		return tr(SHIFT_ONE_CODE_LINE)
	return tr(COMPLETION_CODE_LINE)


## On the title's row, left of the words the label actually draws. The
## progress code keeps the right; this one has to stay a pixel clear of the
## centred title and of that code, or the two strings read as one.
func _completion_layout(font: Font) -> Dictionary:
	var code_text := _completion_code_text()
	if code_text.is_empty():
		return {}
	var pattern := _completion_code_pattern()
	var split := pattern.find("%s")
	var label := pattern if split < 0 else pattern.substr(0, split)
	var suffix := "" if split < 0 else pattern.substr(split + 2)
	var title := _title_label()
	var title_top := 26.0
	var title_h := 26.0
	var centred_left := PROGRESS_BOX.end.x
	if title != null:
		title_top = title.position.y
		title_h = title.size.y
		var blocks := _title_blocks(font, title)
		if blocks.size() >= 2:
			centred_left = blocks[1].position.x
	var hint_y := title_top + title_h
	var right_limit := centred_left - 1.0
	var progress := _progress_layout(font)
	if not progress.is_empty():
		hint_y = (progress["hint_rect"] as Rect2).position.y
		right_limit = minf(right_limit, (progress["code_rect"] as Rect2).position.x - 1.0)
	right_limit = minf(right_limit, PROGRESS_BOX.end.x)
	var band_h := maxf(0.0, hint_y - PROGRESS_BOX.position.y)
	var max_w := maxf(0.0, right_limit - PROGRESS_HINT_X)
	var code_size := _fit_code(font, label, code_text, suffix, max_w, band_h)
	var code_w := _code_width(font, label, code_text, suffix, code_size)
	var code_h := _text_height(font, code_size)
	var code_y := _row_y(title_top, title_h, code_h, hint_y)
	return {
		"rect": Rect2(PROGRESS_HINT_X, code_y, code_w, code_h),
		"size": code_size,
		"label": label,
		"code": code_text,
		"suffix": suffix,
	}


func _draw_completion(font: Font) -> void:
	var laid := _completion_layout(font)
	if laid.is_empty():
		return
	var code_size: int = laid["size"]
	var code_rect: Rect2 = laid["rect"]
	var label: String = laid["label"]
	var code_text: String = laid["code"]
	var suffix: String = laid["suffix"]
	var x := code_rect.position.x
	var baseline := code_rect.position.y + font.get_ascent(code_size)
	draw_string(font, Vector2(x, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, code_size, DIM)
	x += _text_width(font, label, code_size)
	draw_string(font, Vector2(x, baseline), code_text, HORIZONTAL_ALIGNMENT_LEFT, -1, code_size, INK)
	if not suffix.is_empty():
		x += _text_width(font, code_text, code_size)
		draw_string(font, Vector2(x, baseline), suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, code_size, DIM)


## Centred on the title's row and held above the hint, the same way the
## progress code is. A line taller than that band is left where centring put
## it; fitting the size is _fit_code's job.
func _row_y(title_top: float, title_h: float, line_h: float, hint_y: float) -> float:
	var band_h := maxf(0.0, hint_y - PROGRESS_BOX.position.y)
	var line_y := title_top + (title_h - line_h) * 0.5
	if line_h <= band_h:
		line_y = clampf(line_y, PROGRESS_BOX.position.y, hint_y - line_h)
	return line_y


## Title text as a bar from the label's left edge, and the same text centred
## the way the label draws it. The code has to clear both.
func _title_blocks(font: Font, title: Label) -> Array[Rect2]:
	var title_font := title.get_theme_font("font")
	if title_font == null:
		title_font = font
	var font_size := title.get_theme_font_size("font_size")
	var text_w := title_font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var from_left := Rect2(title.position.x, title.position.y, text_w, title.size.y)
	var left := title.position.x
	if title.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		left += maxf(0.0, (title.size.x - text_w) * 0.5)
	elif title.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		left += maxf(0.0, title.size.x - text_w)
	var centered := Rect2(left, title.position.y, text_w, title.size.y)
	return [from_left, centered]


func _title_label() -> Label:
	var parent_node := get_parent()
	if parent_node == null:
		return null
	return parent_node.get_node_or_null("Title") as Label


func _fit_line(font: Font, text: String, max_w: float, max_h: float) -> int:
	var size := PROGRESS_NOTE_SIZE
	while size > PROGRESS_MIN_SIZE:
		if _text_width(font, text, size) <= max_w and _text_height(font, size) <= max_h:
			return size
		size -= 1
	return PROGRESS_MIN_SIZE


func _fit_code(font: Font, label: String, code_text: String, suffix: String, max_w: float, max_h: float) -> int:
	var size := PROGRESS_NOTE_SIZE
	while size > PROGRESS_MIN_SIZE:
		if _code_width(font, label, code_text, suffix, size) <= max_w and _text_height(font, size) <= max_h:
			return size
		size -= 1
	return PROGRESS_MIN_SIZE


func _text_width(font: Font, text: String, size: int) -> float:
	if text.is_empty():
		return 0.0
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _text_height(font: Font, size: int) -> float:
	return font.get_ascent(size) + font.get_descent(size)


func _code_width(font: Font, label: String, code_text: String, suffix: String, size: int) -> float:
	return _text_width(font, label, size) + _text_width(font, code_text, size) + _text_width(font, suffix, size)


func _draw_rows(font: Font, origin: Vector2) -> void:
	var rows: Array = menu._rows
	for index in rows.size():
		var row: Dictionary = rows[index]
		var chosen: bool = int(menu.selected) == index
		var top: float = origin.y + index * ROW_H
		if chosen:
			draw_rect(Rect2(origin.x - 6.0, top + 1.0, METER_X + METER_W + 90.0, ROW_H - 3.0), FOCUS_FILL)
			draw_rect(Rect2(origin.x - 6.0, top + 1.0, UiPalette.FOCUS_MARKER, ROW_H - 3.0), FOCUS)
		var x: float = origin.x + METER_X
		var base: float = top + 14.0
		if String(row.get("kind", "bus")) == "text":
			_draw_steps(font, x, top + 4.0, chosen)
			continue
		if String(row.get("kind", "bus")) == "display":
			# FILL and CRISP are both full screen: CRISP in whole pixels.
			_draw_chips(font, x, top + 4.0, chosen, [tr("WINDOW"), tr("FILL"), tr("CRISP")],
				maxi(0, menu.settings.DISPLAY_MODES.find(menu.settings.display_mode())))
			continue
		if String(row.get("kind", "bus")) == "language":
			_draw_language(font, x, top + 4.0, chosen)
			continue
		if String(row.get("kind", "bus")) == "camera":
			_draw_chips(font, x, top + 4.0, chosen, [tr("MOVING"), tr("STEADY")],
				1 if menu.settings.steady_camera() else 0)
			continue
		if String(row.get("kind", "bus")) == "captions":
			_draw_chips(font, x, top + 4.0, chosen, [tr("ON"), tr("OFF")],
				0 if menu.settings.captions() else 1)
			continue
		var value: float = menu.settings.volume(String(row["bus"]))
		var lit := int(round(value * SEGMENTS))
		var seg_w := floorf((METER_W - (SEGMENTS - 1) * 2.0) / SEGMENTS)
		for i in SEGMENTS:
			var seg := Rect2(x + i * (seg_w + 2.0), top + 7.0, seg_w, 7.0)
			if i < lit:
				draw_rect(seg, FOCUS if chosen else STEEL)
			else:
				draw_rect(seg, SEG_OFF)
				UiDraw.frame(self, seg, Color(FAINT, 0.6))
		var label := tr("OFF") if lit == 0 else "%d%%" % int(round(value * 100.0))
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


## The language: one chip, the language named in itself - nine names would
## not fit as chips - with drawn arrows either side while there is another
## language that way.
func _draw_language(font: Font, x: float, top: float, chosen: bool) -> void:
	var codes: Array = menu.settings.available_codes()
	var current: String = menu._shown_language()
	var at := maxi(0, codes.find(current))
	var chip := Rect2(x, top, METER_W, 14.0)
	draw_rect(chip, FOCUS if chosen else STEEL)
	draw_string(font, Vector2(chip.position.x, chip.position.y + 11.0), menu.settings.native_name(current),
		HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 12, FOCUS_INK)
	if at > 0:
		UiDraw.arrow(self, Vector2(chip.position.x + 7.0, chip.position.y + 7.0), "LEFT", FOCUS_INK)
	if at < codes.size() - 1:
		UiDraw.arrow(self, Vector2(chip.end.x - 8.0, chip.position.y + 7.0), "RIGHT", FOCUS_INK)


## A row of mutually exclusive choices as chips, the active one lit.
func _draw_chips(font: Font, x: float, top: float, chosen: bool, labels: Array, active: int) -> void:
	var chip_w := floorf((METER_W - (labels.size() - 1) * CHIP_GAP) / labels.size())
	for i in labels.size():
		var on := i == active
		var chip := Rect2(x + i * (chip_w + CHIP_GAP), top, chip_w, 14.0)
		if on:
			draw_rect(chip, FOCUS if chosen else STEEL)
		else:
			draw_rect(chip, SEG_OFF)
			UiDraw.frame(self, chip, Color(FAINT, 0.8))
		draw_string(font, Vector2(chip.position.x, chip.position.y + 11.0), String(labels[i]),
			HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 12, FOCUS_INK if on else DIM)


## The legend in its own notched frame, its name on a tab over the top edge.
func _draw_legend(font: Font) -> void:
	var frame := LEGEND
	_notched_frame(frame, UiPalette.EDGE)
	var title := tr("CONTROLS")
	var title_w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_rect(Rect2(frame.position.x + 10.0, frame.position.y - 1.0, title_w + 8.0, 3.0), UiPalette.PANEL)
	draw_string(font, Vector2(frame.position.x + 14.0, frame.position.y + 4.0), title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiPalette.HEAD)
	var y := frame.position.y + 12.0
	for line in KEY_ROWS:
		var width := 0.0
		for item in line:
			width += _pair_width(font, InputGlyphs.keys(item[0]), tr(item[1])) + 22.0
		width -= 22.0
		var x := floorf(frame.position.x + (frame.size.x - width) / 2.0)
		for item in line:
			x = _pair(font, x, y, InputGlyphs.keys(item[0]), tr(item[1]), DIM, true) + 22.0
		y += 20.0


## A one-pixel frame with its corners notched two pixels, like the panels'.
func _notched_frame(rect: Rect2, colour: Color) -> void:
	var r := Rect2(rect.position.floor(), rect.size.round())
	draw_rect(Rect2(r.position.x + 2.0, r.position.y, r.size.x - 4.0, 1.0), colour)
	draw_rect(Rect2(r.position.x + 2.0, r.end.y - 1.0, r.size.x - 4.0, 1.0), colour)
	draw_rect(Rect2(r.position.x, r.position.y + 2.0, 1.0, r.size.y - 4.0), colour)
	draw_rect(Rect2(r.end.x - 1.0, r.position.y + 2.0, 1.0, r.size.y - 4.0), colour)
	for corner in [Vector2(1, 1), Vector2(r.size.x - 2.0, 1), Vector2(1, r.size.y - 2.0), Vector2(r.size.x - 2.0, r.size.y - 2.0)]:
		draw_rect(Rect2(r.position + corner, Vector2.ONE), colour)


## The footer's pairs as drawn - [keys, words, side] - in the words of the
## device in the player's hands: on a pad the keys are its buttons (Q is Y),
## and the new-game line is dropped - a pad has no R, and its SELECT resumes;
## NEW GAME stays on the title (R3-02). `side` is "left", the free ways back,
## or "right", the record's erasure in the danger rust. `form`, when set and
## not on a pad and not while R is armed, adds a "form" pair after the ways
## back: a pad press would not open a tab the browser counts as the player's.
static func footer(armed: bool, from_title: bool, form: String = "") -> Array:
	var pairs: Array = []
	var left: Array = TITLE_FOOT if from_title else (ARMED_LEFT if armed else FOOT_LEFT)
	for item in left:
		pairs.append([InputGlyphs.keys(item[0]), String(TranslationServer.translate(item[1])), "left"])
	if not form.is_empty() and not armed:
		var parsed: Array = KeyHintRow.parse(form)
		if not parsed.is_empty():
			var segment: Array = parsed[0]
			# A pad's form button over the pause is X: Y here is the title.
			var keys: Array = [InputGlyphs.PAUSE_FORM_GLYPH] if InputGlyphs.pad else InputGlyphs.keys(segment[0])
			pairs.append([keys, String(segment[1]), "form"])
	if from_title or InputGlyphs.pad:
		return pairs
	var right: Array = ARMED_RIGHT if armed else FOOT_RIGHT
	pairs.append([InputGlyphs.keys(right[0]), String(TranslationServer.translate(right[1])), "right"])
	return pairs


## The first left footer pair — ESC and its words — as _draw_footer paints it,
## in the coordinates row_at takes. The same sums as the paint (footer,
## _pair_width), so a translation or a pad's glyphs cannot drift from the
## click. Computed here, not cached in _draw: the harness asks before a frame.
func resume_pair_rect() -> Rect2:
	var font := _ui_font()
	var host := _menu_host()
	if font == null or host == null:
		return Rect2()
	var armed := host.has_method("erase_armed") and bool(host.erase_armed())
	var pairs := footer(armed, bool(host.get("from_title")))
	if pairs.is_empty():
		return Rect2()
	var pair: Array = pairs[0]
	if String(pair[2]) != "left":
		return Rect2()
	var width := _pair_width(font, pair[0], String(pair[1]))
	# The keycap's own row. The words share its baseline (y + 10 inside a
	# 14-px cap); at most the glyph ink, and never more than 3 px past it.
	var row := Rect2(MARGIN, FOOTER_Y - 1.0, width, FOOTER_CAP_H)
	var baseline := FOOTER_Y + 10.0
	var top := minf(row.position.y, baseline - font.get_ascent(12))
	var bottom := maxf(row.end.y, baseline + font.get_descent(12))
	top = clampf(top, row.position.y - 3.0, row.position.y)
	bottom = clampf(bottom, row.end.y, row.end.y + 3.0)
	row = Rect2(row.position.x, top, width, bottom - top)
	return Rect2(_footer_origin() + row.position, row.size)


## The form pair as _draw_footer paints it, in the coordinates row_at takes.
## Empty when the footer has no form pair. The same vertical extent as the
## resume pair, so a translation cannot drift from the click.
func form_pair_rect() -> Rect2:
	var font := _ui_font()
	var host := _menu_host()
	if font == null or host == null:
		return Rect2()
	var armed := host.has_method("erase_armed") and bool(host.erase_armed())
	var form := ""
	if host.has_method("form_pair_text"):
		form = String(host.form_pair_text())
	var x := MARGIN
	var width := 0.0
	var found := false
	for pair in footer(armed, bool(host.get("from_title")), form):
		if String(pair[2]) == "form":
			width = _pair_width(font, pair[0], String(pair[1]))
			found = true
			break
		if String(pair[2]) != "right":
			x += _pair_width(font, pair[0], String(pair[1])) + 34.0
	if not found:
		return Rect2()
	var row := Rect2(x, FOOTER_Y - 1.0, width, FOOTER_CAP_H)
	var baseline := FOOTER_Y + 10.0
	var top := minf(row.position.y, baseline - font.get_ascent(12))
	var bottom := maxf(row.end.y, baseline + font.get_descent(12))
	top = clampf(top, row.position.y - 3.0, row.position.y)
	bottom = clampf(bottom, row.end.y, row.end.y + 3.0)
	row = Rect2(row.position.x, top, width, bottom - top)
	return Rect2(_footer_origin() + row.position, row.size)


## Where the footer is drawn, in the coordinates row_at takes: the canvas's
## place on the viewport once it is in the tree, its place in the menu before.
func _footer_origin() -> Vector2:
	if is_inside_tree():
		return global_position
	var parent_node := get_parent() as Control
	var origin := position
	if parent_node != null:
		origin += parent_node.position
	return origin


func _draw_footer(font: Font, y: float) -> void:
	var armed: bool = menu.has_method("erase_armed") and bool(menu.erase_armed())
	var form := ""
	if menu.has_method("form_pair_text"):
		form = String(menu.form_pair_text())
	var x := MARGIN
	for pair in footer(armed, bool(menu.get("from_title")), form):
		if String(pair[2]) == "right":
			var width := _pair_width(font, pair[0], pair[1])
			_pair(font, floorf(size.x - MARGIN - width), y, pair[0], pair[1], WARN)
		else:
			# The ways back cost nothing, and neither does opening the form.
			x = _pair(font, x, y, pair[0], pair[1], UiPalette.FREE) + 34.0


## `keys` already in the device's words (InputGlyphs.keys): a word run
## through twice would turn ESC's B into the board's Y.
func _pair_width(font: Font, keys: Array, action: String) -> float:
	var w := 0.0
	for key in keys:
		w += _cap_width(font, String(key)) + 3.0
	return w + 5.0 + font.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x


func _pair(font: Font, x: float, y: float, keys: Array, action: String, tint: Color, flat := false) -> float:
	for key in keys:
		x = (_flat_cap(font, x, y, String(key)) if flat else _cap(font, x, y, String(key))) + 3.0
	x += 5.0
	draw_string(font, Vector2(x, y + 10.0), action, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
	return x + font.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x


func _cap_width(font: Font, key: String) -> float:
	return maxf(14.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8.0)


## A reference keycap: a faint outline and the key's name, no face, no lip.
func _flat_cap(font: Font, x: float, y: float, key: String) -> float:
	var w := _cap_width(font, key)
	var rect := Rect2(floorf(x), floorf(y - 1.0), w, 14.0)
	UiDraw.frame(self, rect, FAINT)
	if UiDraw.ARROWS.has(key):
		UiDraw._arrow(self, (rect.position + rect.size / 2.0).floor(), key, DIM)
	else:
		draw_string(font, Vector2(rect.position.x, rect.position.y + 10.0), key,
			HORIZONTAL_ALIGNMENT_CENTER, w, 12, DIM)
	return x + w


## A keycap: a raised face with a darker lip, the key's name on it.
func _cap(font: Font, x: float, y: float, key: String) -> float:
	var w := _cap_width(font, key)
	UiDraw.draw_keycap(self, Rect2(x, y - 1.0, w, 14.0), key, INK, false, font, 12)
	return x + w
