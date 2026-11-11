extends Control

## The filing screen, drawn as a stack of conclusions instead of a carousel
## paragraph. Pure look: report_panel.gd keeps its state, its labels keep
## their text for the tests, LEFT/RIGHT still turns selected_index.
##
## At a larger TEXT SIZE (report_panel.set_text_scale) everything is measured
## at the words' size (layout()): the question, the header and its keycaps,
## the cards and their stamp, the warning box (as tall as its words) and the
## filing bar. Where the cards no longer fit together the stack shows the
## ones around the focused card and the edges of the rest. At 100% every
## rect and string sits where it always has.

const INK := UiPalette.INK
const INK_DIM := UiPalette.DIM
const AMBER := UiPalette.COST
const EDGE := Color(0.20, 0.25, 0.33)
const CARD_FILL := Color(0.115, 0.15, 0.215)
const CARD_FILL_DIM := Color(0.06, 0.08, 0.125)
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
## A conclusion's words wrap at MEASURE canvas px (studio review round 2,
## R2-08): a line the eye can take in one pass.
const MEASURE := 440.0
## How to choose, as keycaps like every other screen's.
const CHOOSE := "UP/DOWN choose · ESC back"  # i18n
## Filed (studio review round 3, R3-08): FILED in wide caps in a 1-px box
## of the cost's amber, on the chosen card, for the moment the panel holds
## before it goes - the one press that spent the shift, stamped.
const FILED := "FILED"  # i18n
const STAMP_PAD := 6.0
const STAMP_H := 18.0
## The screen at the authored 12 px (layout() at 100%): the question's
## baseline, the gap to the header's, the gap to the first card, the cards'
## column and spacing, a card's padding over and under its words, where the
## words and the focus chevron start in it, the warning box and the bar.
const QUESTION_Y := 26.0
const HEADER_GAP := 22.0
const CARDS_GAP := 8.0
const CARD_X := 16.0
const CARD_W := 608.0
const CARD_SPACING := 8.0
const CARD_PAD_TOP := 13.0
const CARD_PAD_BOTTOM := 5.0
const TEXT_X := 24.0
const CHEVRON_X := 9.0
const WARNING := Rect2(16, 230, 608, 66)
const SUBMIT := Rect2(16, 306, 608, 28)
const AUTHORED_SIZE := 12.0
const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")

var panel: Control
var _wide: Font


func _ready() -> void:
	panel = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(InputGlyphs.GROUP)


## The wide face the FILED stamp is set in.
static func wide_font(fallback: Font) -> Font:
	if ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		return load("res://assets/fonts/forge_pixel_wide.tres")
	return fallback


## The report at a text scale, every number at the words' size and on whole
## canvas pixels; at 100% exactly the screen it always was. `question` is
## the chapter's (wrapped at the cards' width if it must be), `labels` the
## conclusions' words, `warning` what the warning box holds now and
## `spacing` its Label's line spacing: past 100% the box is as tall as its
## words and stands over the bar, and the cards have what is between it and
## the header. The words wrap at MEASURE grown with the text, never past
## where the FILED stamp stands, so a stamped card's words stay clear of it.
static func layout(font: Font, wide: Font, scale: float, question: String, labels: Array,
		warning: String, spacing: float) -> Dictionary:
	var step := maxf(scale, 1.0)
	var size := roundi(AUTHORED_SIZE * step)
	var line := ceilf(font.get_height(size))
	var ascent := roundf(font.get_ascent(size))
	var question_y := QUESTION_Y - 9.0 + ascent
	var question_lines := BoardCanvas.wrap_lines(font, question, size, CARD_W).size()
	var header_y := question_y
	if question_lines > 0:
		header_y += (question_lines - 1) * line + line + roundf((HEADER_GAP - AUTHORED_SIZE) * step)
	var keys_w := ceilf(KeyHintRow.line_width(font, String(TranslationServer.translate(CHOOSE)), size))
	var keys := Rect2(CARD_X + CARD_W - keys_w, header_y - roundf(11.0 * step), keys_w, roundf(14.0 * step))
	var submit_h := roundf(SUBMIT.size.y * step)
	var submit := Rect2(SUBMIT.position.x, SUBMIT.end.y - submit_h, SUBMIT.size.x, submit_h)
	var box := WARNING
	if step > 1.0:
		var words := BoardCanvas.words_height(font, warning, size, WARNING.size.x, spacing)
		box = Rect2(WARNING.position.x, submit.position.y - roundf(10.0 * step) - words, WARNING.size.x, words)
	var below := box.position.y if box.size.y > 0.0 else submit.position.y
	var stamp_pad := roundf(STAMP_PAD * step)
	var stamp_w := ceilf(wide.get_string_size(String(TranslationServer.translate(FILED)), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + stamp_pad * 2.0
	var stamp_x := CARD_W - roundf(12.0 * step) - stamp_w
	var text_x := roundf(TEXT_X * step)
	var measure := minf(roundf(MEASURE * step), stamp_x - roundf(8.0 * step) - text_x)
	var pad_top := roundf(CARD_PAD_TOP * step)
	var pad_bottom := roundf(CARD_PAD_BOTTOM * step)
	var heights: Array = []
	for label in labels:
		heights.append(font.get_multiline_string_size(String(label), HORIZONTAL_ALIGNMENT_LEFT, measure, size).y
			+ pad_top + pad_bottom)
	return {
		"size": size, "scale": step, "line": line, "ascent": ascent,
		"question_y": question_y, "question_lines": question_lines,
		"header_y": header_y, "keys": keys,
		"cards_top": header_y + roundf(CARDS_GAP * step), "cards_bottom": below - roundf(CARDS_GAP * step),
		"spacing": roundf(CARD_SPACING * step), "heights": heights,
		"text_x": text_x, "chevron_x": roundf(CHEVRON_X * step), "measure": measure,
		"text_y": pad_top + ascent,
		"stamp_x": stamp_x, "stamp_w": stamp_w, "stamp_h": roundf(STAMP_H * step), "stamp_pad": stamp_pad,
		"warning": box, "submit": submit,
	}


## The cards the stack shows, [first, end): from the top while the focused
## one fits under the ones before it (with nothing chosen, the first), else
## starting as near the top as lets it, and on down while they fit.
static func card_window(heights: Array, pick: int, room: float, spacing: float) -> Vector2i:
	var count := heights.size()
	if count == 0:
		return Vector2i.ZERO
	var anchor := clampi(pick, 0, count - 1)
	var first := 0
	while first < anchor and _span(heights, first, anchor + 1, spacing) > room + 0.01:
		first += 1
	var end := anchor + 1
	while end < count and _span(heights, first, end + 1, spacing) <= room + 0.01:
		end += 1
	return Vector2i(first, end)


static func _span(heights: Array, first: int, end: int, spacing: float) -> float:
	var total := 0.0
	for index in range(first, end):
		total += float(heights[index])
	return total + spacing * float(maxi(0, end - first - 1))


## The rect of each card the stack shows now, in order: [index, rect].
static func card_rects(l: Dictionary, pick: int) -> Array:
	var heights: Array = l["heights"]
	var top: float = l["cards_top"]
	var window := card_window(heights, pick, float(l["cards_bottom"]) - top, float(l["spacing"]))
	var rects: Array = []
	var y := top
	for index in range(window.x, window.y):
		var rect := Rect2(CARD_X, y, CARD_W, float(heights[index]))
		rects.append([index, rect])
		y += rect.size.y + float(l["spacing"])
	return rects


## The card under `point` in the stack as `_draw` lays it out with `pick`
## chosen, or -1: a click answers the very rects that were drawn, at any
## text size (QA, 21/10).
static func card_index_at(l: Dictionary, pick: int, point: Vector2) -> int:
	for entry in card_rects(l, pick):
		if (entry[1] as Rect2).has_point(point):
			return int(entry[0])
	return -1


## The filing bar `_draw` frames: layout()'s submit rect, at the text size,
## never a Control size the harness has no tree to compute (QA, 21/10).
static func file_bar_rect(l: Dictionary) -> Rect2:
	var bar: Rect2 = l["submit"]
	return bar


## The picked card as the stack draws it, -1 until one is chosen.
static func pick_index(selected: int, count: int) -> int:
	return -1 if selected < 0 or count == 0 else wrapi(selected, 0, count)


## The FILED stamp's box on `card`: at its right end, vertically centred,
## clear of the words.
static func stamp_rect(l: Dictionary, card: Rect2) -> Rect2:
	var height: float = l["stamp_h"]
	return Rect2(card.position.x + float(l["stamp_x"]), card.position.y + floorf((card.size.y - height) / 2.0),
		float(l["stamp_w"]), height)


## The header's keycaps follow the device in hand, like every other row's.
func refresh_glyphs() -> void:
	queue_redraw()


## The keys the header names: how to choose and how to back out - none while
## the FILED stamp stands, when the panel takes no key (R4: they stood over
## the stamp for its whole hold).
func header_keys() -> String:
	var screen: Node = panel if panel != null else get_parent()
	if screen != null and screen.has_method("filed") and bool(screen.filed()):
		return ""
	return tr(CHOOSE)


## The header's ESC pair — the keycap and its word — as _draw lays the keys
## line out in layout()'s keys rect. Empty when the header names no keys.
## Found by the key, so a translation of "back" still answers; computed here,
## not from a frame, so the harness can ask before anything is drawn.
func back_pair_rect() -> Rect2:
	if panel == null:
		panel = get_parent() as Control
	if panel == null or not ("hypotheses" in panel) or (panel.hypotheses as Array).is_empty():
		return Rect2()
	var keys := header_keys()
	if keys.is_empty():
		return Rect2()
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return Rect2()
	var l := _layout(font)
	var box: Rect2 = l["keys"]
	return _key_pair_rect(font, keys, box, int(l["size"]), "ESC")


## The pair whose keys include `key`, as draw_line_of_keys lays `text` out in
## `box`: its width, and the cap's height where the line centres the caps.
static func _key_pair_rect(font: Font, text: String, box: Rect2, font_size: int, key: String) -> Rect2:
	var pairs: Array = KeyHintRow.parse(text)
	var found := -1
	for index in pairs.size():
		var keys: Array = (pairs[index] as Array)[0]
		if keys.has(key):
			found = index
			break
	if found < 0:
		return Rect2()
	for pair in pairs:
		(pair as Array)[0] = InputGlyphs.keys((pair as Array)[0])
	var gap := KeyHintRow._gap(KeyHintRow.PAIR_GAP, font_size)
	var total := KeyHintRow.line_width(font, text, font_size)
	var x := floorf(box.position.x + (box.size.x - total) / 2.0)
	var cap_h := KeyHintRow.cap_height(font_size)
	var top := floorf(box.position.y + (box.size.y - cap_h) / 2.0)
	for index in pairs.size():
		var item: Array = pairs[index]
		var pair_width := KeyHintRow._pair_width(font, item, font_size)
		if index == found:
			return Rect2(x, top, pair_width, cap_h)
		x += pair_width + gap
	return Rect2()


func _draw() -> void:
	if panel == null or not "hypotheses" in panel:
		return
	var font := get_theme_default_font()
	var l := _layout(font)
	var size: int = l["size"]
	var step: float = l["scale"]
	# The filing bar: full width, lit edge - the one irreversible press on
	# this screen gets the plate the keycap row sits on.
	# Amber only over a conclusion the record would take: with nothing chosen,
	# or one it refuses, nothing will be spent and the bar is a quiet note.
	var can_file: bool = not panel.has_method("can_file") or panel.can_file()
	var bar := file_bar_rect(l)
	draw_rect(bar, CARD_FILL)
	UiDraw.frame(self, bar, AMBER if can_file else EDGE)
	var question := String(panel.central_question)
	if int(l["question_lines"]) > 1:
		draw_multiline_string(font, Vector2(CARD_X, float(l["question_y"])), question,
			HORIZONTAL_ALIGNMENT_LEFT, CARD_W, size, -1, INK_DIM)
	elif not question.is_empty():
		draw_string(font, Vector2(CARD_X, float(l["question_y"])), question,
			HORIZONTAL_ALIGNMENT_LEFT, CARD_W, size, INK_DIM)
	var count: int = panel.hypotheses.size()
	if count == 0:
		return
	var y: float = l["header_y"]
	draw_string(font, Vector2(CARD_X, y), tr("FILE ONE CONCLUSION"),
		HORIZONTAL_ALIGNMENT_LEFT, roundf(400.0 * step), size, UiPalette.HEAD)
	# Measured from CHOOSE either way, so "1 of 3" stays put as the keys go.
	var keys_rect: Rect2 = l["keys"]
	var keys := header_keys()
	if not keys.is_empty():
		KeyHintRow.draw_line_of_keys(self, font, keys, keys_rect, size, INK_DIM)
	# No card is focused until the player picks one (R3-01).
	var pick := pick_index(int(panel.selected_index), count)
	var where := where_text(pick, count)
	var where_w := ceilf(font.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	draw_string(font, Vector2(keys_rect.position.x - roundf(14.0 * step) - where_w, y), where,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK_DIM)
	var shown := card_rects(l, pick)
	for entry in shown:
		var index: int = entry[0]
		var rect: Rect2 = entry[1]
		var text := String(panel.hypotheses[index].get("label", ""))
		var chosen := index == pick
		var words_y := rect.position.y + float(l["text_y"])
		draw_rect(rect, CARD_FILL if chosen else CARD_FILL_DIM)
		UiDraw.frame(self, rect, UiPalette.FOCUS if chosen else EDGE)
		if chosen:
			# The focused conclusion (studio review, UI-01): near-white, its
			# marker at the left; the amber is the filing bar's.
			draw_rect(Rect2(rect.position.x, rect.position.y, UiPalette.FOCUS_MARKER, rect.size.y), UiPalette.FOCUS)
			draw_string(font, Vector2(rect.position.x + float(l["chevron_x"]), words_y), "▸",
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, UiPalette.FOCUS)
		draw_multiline_string(font, Vector2(rect.position.x + float(l["text_x"]), words_y), text,
			HORIZONTAL_ALIGNMENT_LEFT, float(l["measure"]), size, -1,
			INK if chosen else INK_DIM)
		if chosen and panel.has_method("filed") and panel.filed():
			_stamp(l, rect, font)
	if not shown.is_empty():
		_stack_edges(shown, count)


## The header's count: which card of how many, or none yet.
static func where_text(pick: int, count: int) -> String:
	return String(TranslationServer.translate("%d of %d")) % [pick + 1, count] if pick >= 0 \
		else String(TranslationServer.translate("none chosen"))


## The layout the panel lays the report out in (report_panel.report_layout),
## or the 100% one for a canvas without it.
func _layout(font: Font) -> Dictionary:
	if panel.has_method("report_layout"):
		return panel.report_layout()
	var labels: Array = []
	for entry in panel.hypotheses:
		labels.append(String((entry as Dictionary).get("label", "")))
	return layout(font, _wide_face(font), 1.0, String(panel.central_question), labels, "", 3.0)


func _wide_face(font: Font) -> Font:
	if _wide == null:
		_wide = wide_font(font)
	return _wide


## Where the stack has cards out of view (a larger text size, the cards too
## tall to stand together), the edges of the ones behind: two short rules
## over the first card shown or under the last, the way a stack of paper
## shows its depth.
func _stack_edges(shown: Array, count: int) -> void:
	var top: Rect2 = shown[0][1]
	var last: Rect2 = shown[shown.size() - 1][1]
	if int(shown[0][0]) > 0:
		draw_rect(Rect2(top.position.x + 4.0, top.position.y - 2.0, top.size.x - 8.0, 1.0), EDGE)
		draw_rect(Rect2(top.position.x + 8.0, top.position.y - 4.0, top.size.x - 16.0, 1.0), EDGE)
	if int(shown[shown.size() - 1][0]) < count - 1:
		draw_rect(Rect2(last.position.x + 4.0, last.end.y + 1.0, last.size.x - 8.0, 1.0), EDGE)
		draw_rect(Rect2(last.position.x + 8.0, last.end.y + 3.0, last.size.x - 16.0, 1.0), EDGE)


## The FILED stamp at the card's right end, vertically centred, clear of
## the words (which wrap from the card's left, never as far as the stamp).
func _stamp(l: Dictionary, card: Rect2, font: Font) -> void:
	var face := _wide_face(font)
	var box := stamp_rect(l, card)
	var size: int = l["size"]
	draw_rect(box, CARD_FILL)
	UiDraw.frame(self, box, AMBER)
	draw_string(face, Vector2(box.position.x + float(l["stamp_pad"]),
		box.position.y + floorf((box.size.y + float(size)) / 2.0) - 2.0), tr(FILED),
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, AMBER)
