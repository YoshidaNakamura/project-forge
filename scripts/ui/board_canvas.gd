extends Control

## The case board, drawn as a desk: tabs, the case as built, the evidence.
##
## Across the top, one tab per thing the board asks for - each slot with its
## price (n of the minimum, green once it holds), the connections, the file.
## LEFT/RIGHT moves between tabs, and under them the tab's own question. Left
## pane: the case as it stands, every slot and what is pinned to it, in full.
## Right pane: what could go in the focused tab, the current pick marked, the
## pinned ones marked. The full readout of the pick lives in EvidenceText
## beneath, which the fit test measures.
##
## Every entry wears an icon for what kind of thing it is - a person, a
## place, a moment, and for evidence where it came from (an object in the
## room, a terminal, a camera still, something someone said) - so the list
## reads as a case file, not a column of titles.
##
## Pure look: case_board.gd keeps the state machine and every label's text.
## Redrawn once per _refresh(), never per frame.
##
## At a larger TEXT SIZE (case_board.set_text_scale) the board is measured
## at the words' size (frame()): the tabs, the prompt, the rows, the pane
## headers and the keycaps grow with them; the panes keep their x. The
## readout takes the height the focused tab's words need, MEASURE x the
## scale wide, and the panes what is left - never fewer than MIN_ROWS rows,
## each list scrolling to its focused entry. THE CASE stacks a slot's
## entries under its name once they no longer fit beside it, and an entry
## whose tag no longer fits beside its title carries it on a row below. At
## 100% every rect and every string sits where it always has.

const INK := UiPalette.INK
const INK_DIM := UiPalette.DIM
# Unfocused labels and quiet notes: content, so DIM (R2-08) - FAINT is for
# what is disabled or decorative.
const INK_FAINT := UiPalette.DIM
const AMBER := UiPalette.COST
const GREEN := UiPalette.OK
const PANE_FILL := Color(0.035, 0.05, 0.08, 0.92)
const PANE_EDGE := Color(0.20, 0.25, 0.33)
const PICK_FILL := Color(0.14, 0.11, 0.07)
const TAB_FILL := Color(0.05, 0.07, 0.11)
## The focused tab, slot or row (studio review, UI-01): near-white, on a
## neutral fill, with a FOCUS_MARKER-px bar at its left. Amber stays for
## what spends the shift - here, filing.
const FOCUS := UiPalette.FOCUS
const FOCUS_FILL := Color(0.10, 0.12, 0.16)
const MARK := float(UiPalette.FOCUS_MARKER)
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

## The frame at the authored 12 px (frame() at 100%).
const TABS_Y := 26.0
const TAB_H := 15.0
const PROMPT_Y := 53.0
const PANE_TOP := 62.0
const PANE_BOTTOM := 200.0
const LEFT_PANE := Rect2(12, PANE_TOP, 300, PANE_BOTTOM - PANE_TOP)
const RIGHT_PANE := Rect2(320, PANE_TOP, 308, PANE_BOTTOM - PANE_TOP)
const ROW := 13.0
const HEADER := 17.0
const VALUE_X := 86.0
## The question's line (the Title label), the readout (EvidenceText, a
## MEASURE-wide column under the panes), the rule over it and the hint row.
const TITLE := Rect2(16, 6, 608, 23)
const READOUT := Rect2(120, 208, 400, 125)
const RULE_Y := 204.0
const HINT := Rect2(16, 335, 608, 23)
const MEASURE := 400.0
## The panes' outer edges: the tabs, the prompt and the rule span them.
const SIDE := 12.0
const SPAN := 616.0
## The fewest rows a pane keeps when a larger text size makes the readout
## tall: its lists scroll to the focused entry instead.
const MIN_ROWS := 3
const AUTHORED_SIZE := 12.0
## A Label's line spacing (the theme's default): the readout is one.
const LINE_SPACING := 3.0
## EvidenceIcon's sheet: 10x10 each, white, tinted with the row's ink.
const ICON := EvidenceIcon.SIZE
## What an icon adds to a row's text inset.
const ICON_STEP := 14.0
## Where a stacked slot's entries start in THE CASE (case_rows).
const CASE_INDENT := 17.0
## The offer lists' insets: the focus chevron, an entry's icon, a
## connection's second line.
const CHEVRON_X := 7.0
const OFFER_X := 18.0
const TAIL_X := 26.0
const RELATIONS_PROMPT := "How do the pieces connect? Connections are yours; they do not count towards filing."  # i18n
const FILE_PROMPT := "File when every slot holds. A filed report cannot be revised."  # i18n
const NOTHING_YET := "Nothing gathered yet."  # i18n
const NO_LINKS_YET := "Gather both ends of a link first."  # i18n
const MADE := "MADE"  # i18n
## The tag of a card pinned in a slot its clue does not name: it stands
## there, and the gate does not count it (R4-02).
const UNCOUNTED := "DOES NOT ANSWER THIS"  # i18n
## T30 (board_play_v2 on): a slot's price is its pins, not the gate's count.
const PINNED_COUNT := "%d pinned"  # i18n
## T30: the stamp three true links earn, naming none of them (T28, proposal 1).
const LINK_STAMP := "THREE LINKS HOLD"  # i18n
## T30b: the stamp by the shift's check size (its board's link_check).
const STAMP_WORDS := {2: "TWO LINKS HOLD", 3: LINK_STAMP}  # i18n
const STAMP_ANY := "%d LINKS HOLD"  # i18n
## T30b: the tag of a link the check has locked - shown, it holds.
const HOLDS := "HOLDS"  # i18n
## T30: the picker's line under the tabs, step by step.
const LINK_PROMPT_FROM := "Draw a link: a piece, a verb, a piece. Unchecked links: %d of %d."  # i18n
const LINK_PROMPT_VERB := "%s ... how do they connect? ESC goes back."  # i18n
const LINK_PROMPT_TO := "%s ... to what? ESC goes back."  # i18n
## The board's slots by name. The ids are the content's; the names the board
## shows are the interface's, so they read in the player's language - one
## per slot the shipped chapters ask (a new slot shows its id in capitals).
const SLOT_NAMES := ["ACTOR", "SEQUENCE", "MOTIVE", "PURPOSE", "MECHANISM", "DESIGN"]  # i18n
const SLOT_NAMES_3 := ["ORIGIN", "AUTHORITY", "INTENT"]  # i18n


## A slot's name as the board, the HUD and the readiness lines show it.
static func slot_name(id: String) -> String:
	return String(TranslationServer.translate(id.to_upper()))

var panel: Control
var _wide: Font


func _ready() -> void:
	panel = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		_wide = load("res://assets/fonts/forge_pixel_wide.tres")


## The board this canvas draws for. _ready sets it, but a scene added to a
## root not yet in the tree (the mouse tests) has no _ready: ask the parent.
func _screen() -> Control:
	if panel == null:
		panel = get_parent() as Control
	return panel


## The face the canvas draws in, and the theme's fallback before the scene is
## in a tree.
func _font() -> Font:
	var font := get_theme_default_font()
	return font if font != null else ThemeDB.fallback_font


func _draw() -> void:
	var screen := _screen()
	if screen == null or not "focus_order" in screen:
		return
	var order: Array = screen.focus_order
	if order.is_empty():
		return
	var font := _font()
	var focus := String(order[wrapi(int(screen.focus_index), 0, order.size())])
	var f := _frame(font)
	_draw_tabs(font, order, focus, f)
	_draw_prompt(font, focus, f)
	_draw_case(font, focus, f)
	_draw_offers(font, focus, f)
	var rule_y: float = f["rule_y"]
	if rule_y >= 0.0:
		draw_line(Vector2(SIDE, rule_y), Vector2(SIDE + SPAN, rule_y), PANE_EDGE, 1.0)


## The frame the board is laid out in at its text size (case_board.
## board_frame - the readout's height is the panel's to know), or the 12-px
## one for a canvas without a panel that says.
func _frame(font: Font) -> Dictionary:
	var screen := _screen()
	if screen != null and screen.has_method("board_frame"):
		return screen.board_frame()
	return frame(font, 1.0)


# --- the frame ----------------------------------------------------------------

## The words' size at a TEXT SIZE step: 12 px at 100%.
static func font_size_for(scale: float) -> int:
	return roundi(AUTHORED_SIZE * maxf(scale, 1.0))


## The board's frame at a text scale, every number measured at the words'
## size and on whole canvas pixels - at 100% exactly the constants above:
## the question's line; the tabs (TAB_H tall at 12, a line and three); the
## prompt's baseline; the panes, their rows and headers; the readout, the
## rule over it and the hint row at the bottom. `readout_h` is what the
## focused tab's readout needs past 100% (case_board.readout_need): the
## readout gets that, capped so each pane keeps MIN_ROWS rows, and the
## panes the rest; 0 - the FILE tab reads nothing there - gives the panes
## the whole height and draws no rule. At 100% the readout keeps the
## 125 px it always had, whatever it shows.
static func frame(font: Font, scale: float, readout_h: float = 0.0) -> Dictionary:
	var step := maxf(scale, 1.0)
	var size := font_size_for(step)
	var line := ceilf(font.get_height(size))
	var ascent := roundf(font.get_ascent(size))
	var descent := ceilf(font.get_descent(size))
	var tabs_y := TITLE.position.y + line + 8.0
	var tab_h := line + 3.0
	var prompt_y := tabs_y + tab_h + 3.0 + ascent
	var pane_top := prompt_y + descent + 6.0
	var row := line + 1.0
	var header := line + 5.0
	var hint_h := line + 11.0
	var hint := Rect2(HINT.position.x, HINT.end.y - hint_h, HINT.size.x, hint_h)
	var readout_bottom := hint.position.y - 2.0
	# A pane's least height: its header, MIN_ROWS rows and their margin; the
	# rule and its gaps sit between it and the readout.
	var cap := readout_bottom - (pane_top + header + 1.0 + MIN_ROWS * row + 2.0) - 8.0
	var height := READOUT.size.y if step <= 1.0 else clampf(ceilf(readout_h), 0.0, cap)
	var width := readout_width(step)
	var readout := Rect2(floorf(320.0 - width / 2.0), readout_bottom - height, width, height)
	var rule_y := readout.position.y - 4.0 if height > 0.0 else -1.0
	var pane_bottom := rule_y - 4.0 if height > 0.0 else readout_bottom - 2.0
	return {
		"size": size, "scale": step, "line": line, "ascent": ascent,
		"title": Rect2(TITLE.position, Vector2(TITLE.size.x, line + 11.0)),
		"tabs_y": tabs_y, "tab_h": tab_h, "prompt_y": prompt_y,
		"left": Rect2(LEFT_PANE.position.x, pane_top, LEFT_PANE.size.x, pane_bottom - pane_top),
		"right": Rect2(RIGHT_PANE.position.x, pane_top, RIGHT_PANE.size.x, pane_bottom - pane_top),
		"row": row, "header": header, "lift": 1.0 + ascent,
		"value_x": roundf(VALUE_X * step),
		"readout": readout, "readout_cap": cap, "rule_y": rule_y, "hint": hint,
	}


## The readout's width at a text scale: MEASURE grown with the words, as the
## dialogue's reading column grows, inside the panes' span.
static func readout_width(scale: float) -> float:
	return minf(SPAN - 16.0, roundf(MEASURE * maxf(scale, 1.0)))


## `text`'s lines as a Label with smart word wrap breaks them at `width`.
static func wrap_lines(font: Font, text: String, size: int, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	if font == null or text.is_empty():
		return lines
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.width = width
	paragraph.add_string(text, font, size)
	for index in paragraph.get_line_count():
		var span := paragraph.get_line_range(index)
		lines.append(text.substr(span.x, span.y - span.x).strip_edges())
	return lines


## The height a Label needs for `text` at `width`: each line a font height,
## LINE_SPACING between them - what the readout and the report's warning
## box clip their words to.
static func words_height(font: Font, text: String, size: int, width: float,
		spacing: float = LINE_SPACING) -> float:
	var count := wrap_lines(font, text, size, width).size()
	if count == 0:
		return 0.0
	return count * ceilf(font.get_height(size)) + (count - 1) * spacing


## The window of a list that `room` px show, the picked entry always in it
## and as near its middle as the ends allow: entries are added above and
## below it in turn, above first, while they fit. For entries of one height
## that is the centred window the lists always drew (pick - fits / 2,
## clamped to the ends). Returns [first, end).
static func list_window(heights: Array, pick: int, room: float) -> Vector2i:
	var count := heights.size()
	if count == 0:
		return Vector2i.ZERO
	var at := clampi(pick, 0, count - 1)
	var first := at
	var end := at + 1
	var used := float(heights[at])
	var above := true
	var shut_above := false
	var shut_below := false
	while not (shut_above and shut_below):
		if above and not shut_above:
			if first > 0 and used + float(heights[first - 1]) <= room + 0.01:
				first -= 1
				used += float(heights[first])
			else:
				shut_above = true
		elif not above and not shut_below:
			if end < count and used + float(heights[end]) <= room + 0.01:
				used += float(heights[end])
				end += 1
			else:
				shut_below = true
		above = not above
	return Vector2i(first, end)


## The rows a list draws in `pane` from baseline `y`, the pick in the window
## (list_window): each entry's rect, the one its focus fill covers, so a
## click lands on the row that is drawn. Returns [first, end) too, for the
## scroll marks.
static func entry_rows(pane: Rect2, y: float, entries: Array, pick: int, f: Dictionary) -> Dictionary:
	var row: float = f["row"]
	var lift: float = f["lift"]
	var heights: Array = []
	for entry in entries:
		heights.append(float((entry as Dictionary)["rows"]) * row)
	var window := list_window(heights, pick, pane.end.y - (y - lift))
	var rows: Array = []
	var top := y - lift
	for index in range(window.x, window.y):
		rows.append({"index": index, "rect": Rect2(pane.position.x + 1.0, top, pane.size.x - 2.0, heights[index])})
		top += float(heights[index])
	return {"first": window.x, "end": window.y, "rows": rows}


# --- tabs -------------------------------------------------------------------

## The tab strip in frame `f`: each tab's rect, where its name and price
## start and their baseline, left to right from the panes' edge. `entries`
## are [name, price]. Past 100% the padding grows with the words while the
## strip still fits the panes' span; else it keeps its 12-px padding, and
## tightens past that if it must (shift three's six tabs at 150%, a full
## board's prices on them). At 100% it is the strip it always was.
static func tab_strip(font: Font, entries: Array, f: Dictionary) -> Array:
	var step: float = f["scale"]
	var strip := _tab_strip(font, entries, f, roundf(7.0 * step), roundf(6.0 * step), roundf(5.0 * step))
	if step <= 1.0:
		return strip
	for padding in [[7.0, 6.0, 5.0], [5.0, 5.0, 3.0]]:
		if strip.is_empty() or (strip[strip.size() - 1]["rect"] as Rect2).end.x <= SIDE + SPAN:
			break
		strip = _tab_strip(font, entries, f, padding[0], padding[1], padding[2])
	return strip


static func _tab_strip(font: Font, entries: Array, f: Dictionary, pad: float, price_gap: float,
		gap: float) -> Array:
	var size: int = f["size"]
	var height: float = f["tab_h"]
	var strip: Array = []
	var x := SIDE
	for entry in entries:
		var name_w := ceilf(font.get_string_size(String(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		var price := String(entry[1])
		var price_w := 0.0 if price.is_empty() \
			else ceilf(font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + price_gap
		var rect := Rect2(x, float(f["tabs_y"]), name_w + price_w + pad * 2.0, height)
		strip.append({
			"rect": rect, "name_x": x + pad, "price_x": x + pad + name_w + price_gap,
			"base": rect.position.y + floorf((height + float(size)) / 2.0) - 2.0,
		})
		x += rect.size.x + gap
	return strip


func _draw_tabs(font: Font, order: Array, focus: String, f: Dictionary) -> void:
	var size: int = f["size"]
	var entries := tab_entries()
	var strip := tab_strip(font, entries, f)
	for index in strip.size():
		var id := String(order[index])
		var tab: Dictionary = strip[index]
		var rect: Rect2 = tab["rect"]
		var on := id == focus
		draw_rect(rect, FOCUS_FILL if on else TAB_FILL)
		UiDraw.frame(self, rect, FOCUS if on else PANE_EDGE)
		if on:
			draw_rect(Rect2(rect.position.x, rect.position.y, MARK, rect.size.y), FOCUS)
		var base: float = tab["base"]
		draw_string(font, Vector2(float(tab["name_x"]), base), String(entries[index][0]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, FOCUS if on else INK_DIM)
		if not String(entries[index][1]).is_empty():
			draw_string(font, Vector2(float(tab["price_x"]), base), String(entries[index][1]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, _price_color(id))


## The tab under `point`, in viewport coordinates, or -1: the strip _draw_tabs
## lays out, at the frame the board is drawn in (QA, 21/10: the board took
## keys only).
func tab_index_at(point: Vector2) -> int:
	var screen := _screen()
	if screen == null or not "focus_order" in screen:
		return -1
	var font := _font()
	var f := _frame(font)
	var strip := tab_strip(font, tab_entries(), f)
	for index in strip.size():
		if (strip[index]["rect"] as Rect2).has_point(point):
			return index
	return -1


## The tabs' entries as the board would draw them now: [name, price].
func tab_entries() -> Array:
	var entries: Array = []
	for entry in panel.focus_order:
		entries.append([_tab_name(String(entry)), _tab_price(String(entry))])
	return entries


func _tab_name(id: String) -> String:
	match id:
		"report":
			return tr("FILE")
		"relations":
			return tr("CONNECTIONS")
	return slot_name(id)


func _tab_price(id: String) -> String:
	if id == "relations":
		return str(_placed_relations().size())
	if id == "report":
		return ""
	if v2():
		return tr(PINNED_COUNT) % _placed_in(id).size()
	var minimum := int(panel.slot_minimums.get(id, 0))
	if minimum <= 0:
		return ""
	return "%d/%d" % [_valid_in(id), minimum]


func _price_color(id: String) -> Color:
	if id == "relations":
		return INK if _placed_relations().size() > 0 else INK_FAINT
	if v2():
		# Pins, in ink, whether or not they hold: the gate answers at FILE.
		return INK if not _placed_in(id).is_empty() else INK_FAINT
	var minimum := int(panel.slot_minimums.get(id, 0))
	return GREEN if _valid_in(id) >= minimum else INK_FAINT


## What a slot holds by the gate's count - collected, report-valid evidence,
## each piece once (case_board_state.valid_evidence_count). A pin is not a
## piece: Mara Vale alone in ACTOR priced it 1/1 in green, and the filing was
## refused for a slot that held 0 of 1 (R3-01).
func _valid_in(slot_id: String) -> int:
	if panel.board == null or not panel.board.has_method("valid_evidence_count"):
		return 0
	return int(panel.board.valid_evidence_count(slot_id, panel.evidence))


## The tag beside a pinned entry: PINNED for evidence that counts in
## `slot_id`; for evidence whose clue does not name the slot, that it does
## not answer it (R4-02 - it was PINNED in green over a slot short of it);
## for a person or a place, which the gate does not count, what it is.
func _pinned_tag(node_id: String, slot_id := "") -> String:
	var node: Dictionary = panel.node_definitions.get(node_id, {})
	var evidence_id := String(node.get("evidence_id", ""))
	if evidence_id.is_empty():
		return "named — not evidence"  # i18n
	if v2():
		return "PINNED"  # i18n
	if not slot_id.is_empty() and panel.evidence != null and panel.evidence.has_method("slots_for") \
			and not (panel.evidence.slots_for(evidence_id) as Array).has(slot_id):
		return UNCOUNTED
	return "PINNED"  # i18n


## The line under the tabs: the focused slot's own question, or what the
## connections and the file are for.
func prompt_text(focus: String) -> String:
	if focus == "relations" and v2():
		var screen := _screen()
		var step := int(screen.link_step) if screen != null and "link_step" in screen else 0
		if step == 1:
			return tr(LINK_PROMPT_VERB) % String(screen.link_so_far())
		if step == 2:
			return tr(LINK_PROMPT_TO) % String(screen.link_so_far())
		var drafts := int(screen.board.drafts_count()) if screen != null and screen.board != null \
			and screen.board.has_method("drafts_count") else 0
		return tr(LINK_PROMPT_FROM) % [drafts, CaseBoardState.MAX_DRAFTS]
	if focus == "relations":
		return tr(RELATIONS_PROMPT)
	if focus == "report":
		return tr(FILE_PROMPT)
	return String(panel.slot_prompts.get(focus, ""))


func _draw_prompt(font: Font, focus: String, f: Dictionary) -> void:
	draw_string(font, Vector2(SIDE, float(f["prompt_y"])), prompt_text(focus), HORIZONTAL_ALIGNMENT_LEFT,
		SPAN, int(f["size"]), INK_DIM)


# --- left: the case as built ------------------------------------------------

## Whether THE CASE sets a slot's entries beside its name, at the value
## column: always at 100%, and past it while the chapter's widest entry still
## fits there. Else each entry stacks on a row of its own under its slot.
func case_side_by_side(font: Font, f: Dictionary) -> bool:
	if float(f["scale"]) <= 1.0:
		return true
	var widest := 0.0
	for node_id in panel.node_definitions:
		widest = maxf(widest, ceilf(font.get_string_size(_title_of(String(node_id)),
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(f["size"])).x))
	return float(f["value_x"]) + ICON_STEP + widest + 8.0 <= LEFT_PANE.size.x


## THE CASE, row by row: {slot, node, dash} - a row naming its slot (and,
## side by side, the slot's first entry, or a dash for none), a row of an
## entry alone, and last the connections' row (slot "relations").
func case_rows(font: Font, f: Dictionary) -> Array:
	var stacked := not case_side_by_side(font, f)
	var rows: Array = []
	for slot in panel.slot_order:
		var id := String(slot)
		var pinned := _placed_in(id)
		var first := 0 if pinned.is_empty() or stacked else 1
		rows.append({"slot": id, "node": "" if first == 0 else String(pinned[0]), "dash": pinned.is_empty(), "in": id})
		for index in range(first, pinned.size()):
			rows.append({"slot": "", "node": String(pinned[index]), "dash": false, "in": id})
	rows.append({"slot": "relations", "node": "", "dash": false, "in": "relations"})
	return rows


## The row THE CASE keeps in view: the focused slot's (or the connections');
## the top for the file.
func _case_anchor(rows: Array, focus: String) -> int:
	for index in rows.size():
		if String((rows[index] as Dictionary)["slot"]) == focus:
			return index
	return 0


func _draw_case(font: Font, focus: String, f: Dictionary) -> void:
	var pane: Rect2 = f["left"]
	_pane(pane)
	var y := _pane_header(pane, tr("THE CASE"), f)
	var size: int = f["size"]
	var row: float = f["row"]
	var lift: float = f["lift"]
	var value_x: float = f["value_x"]
	var entry_x: float = value_x if case_side_by_side(font, f) else CASE_INDENT
	var rows := case_rows(font, f)
	# Every row whose baseline stands at least 4 px over the pane's bottom;
	# more than that and the window keeps the focused slot in view.
	var fits := maxi(1, int(floorf((pane.end.y - 4.0 - y) / row)) + 1)
	var start := clampi(_case_anchor(rows, focus), 0, maxi(0, rows.size() - fits))
	var end := mini(rows.size(), start + fits)
	var made := _placed_relations().size()
	for index in range(start, end):
		var entry: Dictionary = rows[index]
		var slot := String(entry["slot"])
		var node_id := String(entry["node"])
		if not slot.is_empty():
			var on := slot == focus
			if on:
				draw_rect(Rect2(pane.position.x + 1, y - lift, MARK, row), FOCUS)
			draw_string(font, Vector2(pane.position.x + 9.0, y),
				tr("CONNECTIONS") if slot == "relations" else slot_name(slot),
				HORIZONTAL_ALIGNMENT_LEFT, value_x - 12.0, size, FOCUS if on else INK_FAINT)
			if slot == "relations":
				draw_string(font, Vector2(pane.position.x + value_x, y), tr("%d made") % made if made > 0 else "—",
					HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK if made > 0 else INK_FAINT)
			elif bool(entry["dash"]):
				draw_string(font, Vector2(pane.position.x + value_x, y), "—",
					HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK_FAINT)
		if not node_id.is_empty():
			_draw_icon(node_id, Vector2(pane.position.x + entry_x, _icon_top(y, f)), INK_DIM)
			# A person or a place on a slot is named there, not counted, and so
			# is a card its clue does not name for the slot: DIM.
			var counts := _pinned_tag(node_id, String(entry.get("in", ""))) == "PINNED"
			draw_string(font, Vector2(pane.position.x + entry_x + ICON_STEP, y), _title_of(node_id),
				HORIZONTAL_ALIGNMENT_LEFT, pane.size.x - entry_x - ICON_STEP - 8.0, size, INK if counts else INK_DIM)
		y += row
	_scroll_marks(font, pane, f, start > 0, end < rows.size(), true)


# --- right: what could go in the focused tab ---------------------------------

## The focused tab's list as _draw_entries lays it out: its entries, the pick
## and the baseline it starts from, or {} where the pane draws no entries.
## The mouse asks here too, so a click lands on a row that is drawn (QA,
## 21/10: the board took keys only).
func offer_list(font: Font, focus: String, f: Dictionary) -> Dictionary:
	var screen := _screen()
	if screen == null or focus == "report":
		return {}
	var options: Array = []
	if focus == "relations" and v2():
		options = screen.link_choices()
	elif focus == "relations":
		options = screen._available_relations()
	else:
		# Only what the focused slot takes (case_board._offered_nodes).
		options = screen._offered_nodes(focus) if screen.has_method("_offered_nodes") else screen._available_nodes()
	if options.is_empty():
		return {}
	var pick := wrapi(int(screen.option_index), 0, options.size())
	var entries: Array = []
	if focus == "relations" and v2():
		for index in options.size():
			entries.append(link_choice_entry(font, options[index], index == pick, f))
	elif focus == "relations":
		var made := _placed_relation_keys()
		for index in options.size():
			var relation: Dictionary = options[index]
			entries.append(relation_entry(font, relation, index == pick, _relation_key(relation) in made, f))
	else:
		var pinned := _placed_in(focus)
		for index in options.size():
			var node_id := String(options[index])
			entries.append(evidence_entry(font, node_id, index == pick, node_id in pinned, f, focus))
	var pane: Rect2 = f["right"]
	return {"pane": pane, "y": first_row_y(pane, f), "entries": entries, "pick": pick}


func _draw_offers(font: Font, focus: String, f: Dictionary) -> void:
	var pane: Rect2 = f["right"]
	_pane(pane)
	if focus == "report":
		_draw_file(font, f)
		return
	var list := offer_list(font, focus, f)
	var y := _pane_header(pane, tr("CONNECTIONS") if focus == "relations" else tr("EVIDENCE"), f)
	if focus == "relations":
		_draw_stamp(font, pane, f)
	if list.is_empty():
		draw_string(font, Vector2(pane.position.x + 9.0, y),
			tr(NO_LINKS_YET) if focus == "relations" else tr(NOTHING_YET),
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(f["size"]), INK_FAINT)
		return
	_draw_entries(font, pane, float(list["y"]), list["entries"], int(list["pick"]), f)


## The entry under `point`, in viewport coordinates, in the focused tab's
## list, or -1. FILE's one entry is the filing prompt it draws; the index is
## the list's own, as option_index wraps it (QA, 21/10).
func option_index_at(point: Vector2) -> int:
	var screen := _screen()
	if screen == null or not "focus_order" in screen:
		return -1
	var order: Array = screen.focus_order
	if order.is_empty():
		return -1
	var focus := String(order[wrapi(int(screen.focus_index), 0, order.size())])
	var font := _font()
	var f := _frame(font)
	if focus == "report":
		return 0 if file_box_rect(f).has_point(point) else -1
	var list := offer_list(font, focus, f)
	if list.is_empty():
		return -1
	var layout := entry_rows(list["pane"], float(list["y"]), list["entries"], int(list["pick"]), f)
	for item in layout["rows"]:
		if (item["rect"] as Rect2).has_point(point):
			return int(item["index"])
	return -1


## An entry of the evidence list, as rows of lines: its icon and title, and
## for a pinned one its tag - right-aligned beside the title while both fit
## the row (always, at 100%), else on a row of its own under it. Lines are
## {row, text, x, width (the clip), right, color}, the first with its icon.
## `slot_id` is the slot the list is for: the tag says whether it counts there.
func evidence_entry(font: Font, node_id: String, chosen: bool, is_pinned: bool, f: Dictionary,
		slot_id := "") -> Dictionary:
	var size: int = f["size"]
	var tag_key := _pinned_tag(node_id, slot_id) if is_pinned else ""
	var counts := tag_key == "PINNED"
	var tag := tr(tag_key) if is_pinned else ""
	var title := _title_of(node_id)
	var room := RIGHT_PANE.size.x - OFFER_X - ICON_STEP - 8.0
	var tag_w := ceilf(font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) if is_pinned else 0.0
	var title_w := ceilf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var beside := not is_pinned or title_w + 6.0 + tag_w <= room
	var lines: Array = [{
		"row": 0, "text": title, "x": OFFER_X + ICON_STEP, "right": false,
		# The title stops short of the tag, whichever tag it is.
		"width": room - (tag_w + 6.0 if is_pinned and beside else 0.0),
		"color": INK if chosen or (is_pinned and counts) else INK_DIM,
		"icon": node_id, "icon_tint": FOCUS if chosen else (INK if is_pinned else INK_FAINT),
	}]
	if is_pinned:
		lines.append({"row": 0 if beside else 1, "text": tag, "x": 0.0, "right": true,
			"width": RIGHT_PANE.size.x - 8.0, "color": (INK if v2() else GREEN) if counts else INK_DIM})
	return {"rows": 1 if beside else 2, "lines": lines}


## An entry of the T30 picker's list: a piece (as the evidence list draws
## it), a verb, or a link made (as the connections list draws one, MADE).
func link_choice_entry(font: Font, choice: Dictionary, chosen: bool, f: Dictionary) -> Dictionary:
	match String(choice.get("kind", "")):
		"verb":
			return {"rows": 1, "lines": [{"row": 0, "text": _verb(String(choice.get("id", ""))), "x": OFFER_X,
				"right": false, "width": RIGHT_PANE.size.x - OFFER_X - 8.0, "color": INK if chosen else INK_DIM}]}
		"link":
			var locked := bool(choice.get("locked", false))
			return relation_entry(font, choice.get("link", {}), chosen, true, f, tr(HOLDS) if locked else "",
				GREEN if locked else INK)
	return evidence_entry(font, String(choice.get("id", "")), chosen, false, f)


## The stamp beside CONNECTIONS' header, framed, while three true links
## stand (link_stamp_text); left out where the header leaves it no room -
## the readout's first line carries it too.
func _draw_stamp(font: Font, pane: Rect2, f: Dictionary) -> void:
	var stamp := link_stamp_text()
	if stamp.is_empty():
		return
	var size: int = f["size"]
	var head_font: Font = _wide if _wide != null else font
	var head_w := ceilf(head_font.get_string_size(tr("CONNECTIONS"), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var w := ceilf(font.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + 10.0
	if 9.0 + head_w + 12.0 + w > pane.size.x - 8.0:
		return
	var rect := Rect2(pane.end.x - 8.0 - w, pane.position.y + 2.0, w, float(f["line"]) + 2.0)
	draw_rect(rect, PICK_FILL)
	UiDraw.frame(self, rect, GREEN)
	draw_string(font, Vector2(rect.position.x + 5.0, pane.position.y + 3.0 + float(f["ascent"])), stamp,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, GREEN)


## An entry of the connections list: the first piece on its row (MADE at its
## right once the link is on the board), the verb and the second piece on
## the next - wrapped onto more rows when a larger text size needs them, as
## MADE takes a row of its own when it no longer fits beside the first.
func relation_entry(font: Font, relation: Dictionary, chosen: bool, is_made: bool, f: Dictionary,
		tag := "", tag_color := GREEN) -> Dictionary:
	var size: int = f["size"]
	# T30b: a locked link wears HOLDS; every other made link MADE.
	var made_word := tag if not tag.is_empty() else tr(MADE)
	if tag.is_empty() and v2():
		tag_color = INK
	var head := _title_of(String(relation.get("from", "")))
	var tail := "%s  %s" % [_verb(String(relation.get("relation", ""))), _title_of(String(relation.get("to", "")))]
	var room := RIGHT_PANE.size.x - OFFER_X - 8.0
	var made_w := ceilf(font.get_string_size(made_word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) if is_made else 0.0
	var head_w := ceilf(font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var beside := not is_made or head_w + 6.0 + made_w <= room
	var lines: Array = [{"row": 0, "text": head, "x": OFFER_X, "right": false,
		"width": room - (made_w + 6.0 if is_made and beside else 0.0), "color": INK if chosen else INK_DIM}]
	var tail_room := RIGHT_PANE.size.x - TAIL_X - 8.0
	var tail_lines := PackedStringArray([tail])
	if ceilf(font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) > tail_room:
		tail_lines = wrap_lines(font, tail, size, tail_room)
	for index in tail_lines.size():
		lines.append({"row": 1 + index, "text": tail_lines[index], "x": TAIL_X, "right": false,
			"width": tail_room, "color": INK if chosen else INK_FAINT})
	var rows := 1 + tail_lines.size()
	if is_made:
		lines.append({"row": 0 if beside else rows, "text": made_word, "x": 0.0, "right": true,
			"width": RIGHT_PANE.size.x - 8.0, "color": tag_color})
		if not beside:
			rows += 1
	return {"rows": rows, "lines": lines}


## A list's entries in `pane` from the baseline `y`: the window list_window
## gives - the pick in it - the pick on the focus fill with its marker and
## chevron, each line on its row, and a mark where entries are out of view.
func _draw_entries(font: Font, pane: Rect2, y: float, entries: Array, pick: int, f: Dictionary) -> void:
	var size: int = f["size"]
	var row: float = f["row"]
	var lift: float = f["lift"]
	var layout := entry_rows(pane, y, entries, pick, f)
	for item in layout["rows"]:
		var index := int(item["index"])
		var rect: Rect2 = item["rect"]
		var entry: Dictionary = entries[index]
		var base := rect.position.y + lift
		if index == pick:
			draw_rect(rect, FOCUS_FILL)
			draw_rect(Rect2(rect.position.x, rect.position.y, MARK, rect.size.y), FOCUS)
			draw_string(font, Vector2(pane.position.x + CHEVRON_X, base), "▸",
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, FOCUS)
		for item_line in entry["lines"]:
			var line: Dictionary = item_line
			var at := base + float(line["row"]) * row
			if line.has("icon"):
				_draw_icon(String(line["icon"]), Vector2(pane.position.x + OFFER_X, _icon_top(at, f)),
					line["icon_tint"])
			if bool(line["right"]):
				draw_string(font, Vector2(pane.position.x, at), String(line["text"]),
					HORIZONTAL_ALIGNMENT_RIGHT, float(line["width"]), size, line["color"])
			else:
				draw_string(font, Vector2(pane.position.x + float(line["x"]), at), String(line["text"]),
					HORIZONTAL_ALIGNMENT_LEFT, float(line["width"]), size, line["color"])
	_scroll_marks(font, pane, f, int(layout["first"]) > 0, int(layout["end"]) < entries.size())


## The FILE pane: each slot by the gate's count, "short" a quiet DIM (nothing
## is lost by it), and the call as keycaps like every other hint. Whether any
## conclusion would file, and if none the shift's next step, is Main's one
## readiness source (case_board.filing_readiness), so this pane and the
## report never disagree. Opening the report spends nothing, so no amber:
## the frame goes OK-green when the case holds.
const FILE_OPEN := "ENTER open the report"  # i18n
const FILE_REVIEW := "ENTER review — it cannot be filed yet"  # i18n


func _draw_file(font: Font, f: Dictionary) -> void:
	var pane: Rect2 = f["right"]
	var size: int = f["size"]
	var screen := _screen()
	var y := _pane_header(pane, tr("FILE THE REPORT"), f)
	if screen != null:
		for slot in screen.slot_order:
			var id := String(slot)
			draw_string(font, Vector2(pane.position.x + 9.0, y), slot_name(id),
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK_DIM)
			draw_string(font, Vector2(pane.position.x + float(f["value_x"]), y), file_slot_text(id),
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, file_slot_color(id))
			y += float(f["row"])
	var filing: Dictionary = _filing()
	var ready := bool(filing.get("ok", false))
	var step := String(filing.get("step", ""))
	var box := file_box_rect(f)
	draw_rect(box, PICK_FILL)
	UiDraw.frame(self, box, file_frame_color())
	# T30: with the switch on the plate does not say whether the case holds -
	# only whether the shift is far enough along to file (its next step).
	var opens := ready or (v2() and step.is_empty())
	KeyHintRow.draw_line_of_keys(self, font, tr(FILE_OPEN) if opens else tr(FILE_REVIEW), box, size, INK_DIM)
	if not ready and not step.is_empty():
		draw_string(font, Vector2(pane.position.x + 9.0, box.end.y + 6.0 + float(f["ascent"])), tr("next: %s") % step,
			HORIZONTAL_ALIGNMENT_LEFT, pane.size.x - 18.0, size, INK_DIM)


## The T30 board (SettingsService.board_play_v2): no live per-slot tell.
static func v2() -> bool:
	return SettingsService.board_play_v2()


func _filing() -> Dictionary:
	var screen := _screen()
	return screen.filing_readiness() if screen != null and screen.has_method("filing_readiness") else {}


## A slot's line in the FILE pane: the gate's count against the minimum, or
## with the switch on only the pins it holds.
func file_slot_text(id: String) -> String:
	if v2():
		return tr(PINNED_COUNT) % _placed_in(id).size()
	return file_count_text(_valid_in(id), int(panel.slot_minimums.get(id, 0)))


func file_slot_color(id: String) -> Color:
	if v2():
		return INK_DIM
	return GREEN if _valid_in(id) >= int(panel.slot_minimums.get(id, 0)) else INK_DIM


## The FILE plate's frame: OK-green when the case holds; with the switch on
## never, for that is the tell T28's proposal 2 takes away.
func file_frame_color() -> Color:
	if v2():
		return PANE_EDGE
	return GREEN if bool(_filing().get("ok", false)) else PANE_EDGE


## The stamp over CONNECTIONS: with the switch on and three true links on the
## board, LINK_STAMP (x2 at six), naming none; else "".
func link_stamp_text() -> String:
	var screen := _screen()
	if not v2() or screen == null or screen.board == null or not screen.board.has_method("stamps_earned"):
		return ""
	var sets := int(screen.board.stamps_earned())
	if sets <= 0:
		return ""
	var size := int(screen.board.link_threshold())
	var words := tr(String(STAMP_WORDS[size])) if STAMP_WORDS.has(size) else tr(STAMP_ANY) % size
	return words if sets == 1 else "%s ×%d" % [words, sets]


## A slot's line in the FILE pane: the gate's count against the minimum.
static func file_count_text(have: int, minimum: int) -> String:
	var verdict := "holds" if have >= minimum else "short"  # i18n
	return "%d / %d  %s" % [have, minimum, String(TranslationServer.translate(verdict))]


## The FILE pane's keycap plate, its row's baseline at `y`: the pane's width
## less 8 a side, a line and five tall (17 at 12) - room for the cap and its
## lip at every size.
static func file_box(y: float, f: Dictionary) -> Rect2:
	var pane: Rect2 = f["right"]
	return Rect2(pane.position.x + 8.0, y - float(f["lift"]), pane.size.x - 16.0, float(f["line"]) + 5.0)


## The plate _draw_file lays under its counts: the FILE tab's one entry, and
## the point a click on it takes (QA, 21/10).
func file_box_rect(f: Dictionary) -> Rect2:
	var pane: Rect2 = f["right"]
	var y := first_row_y(pane, f)
	var screen := _screen()
	if screen != null:
		y += float(f["row"]) * float(screen.slot_order.size())
	y += roundf(6.0 * float(f["scale"]))
	return file_box(y, f)


# --- furniture ----------------------------------------------------------------

func _pane(rect: Rect2) -> void:
	draw_rect(rect, PANE_FILL)
	UiDraw.frame(self, rect, PANE_EDGE)


## A pane's header in the wide face, its rule under it; returns the first
## row's baseline.
func _pane_header(rect: Rect2, text: String, f: Dictionary) -> float:
	var font: Font = _wide if _wide != null else get_theme_default_font()
	var rule := rect.position.y + float(f["line"]) + 4.0
	draw_string(font, Vector2(rect.position.x + 9.0, rect.position.y + 3.0 + float(f["ascent"])), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, int(f["size"]), INK_FAINT)
	draw_line(Vector2(rect.position.x + 8.0, rule), Vector2(rect.end.x - 8.0, rule), Color(PANE_EDGE, 0.7), 1.0)
	return first_row_y(rect, f)


## The first row's baseline in a pane: under the header and its rule.
static func first_row_y(rect: Rect2, f: Dictionary) -> float:
	return rect.position.y + float(f["header"]) + 1.0 + float(f["lift"])


## Where a row's icon stands, its row's baseline at `y`: centred in the row.
static func _icon_top(y: float, f: Dictionary) -> float:
	return y - float(f["lift"]) + floorf((float(f["row"]) - ICON) / 2.0)


## The marks for a pane's rows out of view: the ▼ at its foot for rows below,
## as it always was; past 100%, where a pane can show as few as MIN_ROWS
## rows, a ▲ at its header for rows above. THE CASE (`any_size`) marks its
## rows above at 100% too: it scrolls to the focused slot at every size, and
## an overflowing case would otherwise open on entries under no slot's name.
func _scroll_marks(font: Font, rect: Rect2, f: Dictionary, above: bool, below: bool,
		any_size: bool = false) -> void:
	if below:
		draw_string(font, Vector2(rect.position.x, rect.end.y - 2.0), "▼",
			HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 8.0, int(f["size"]), INK_FAINT)
	if above and (float(f["scale"]) > 1.0 or any_size):
		# Drawn, not typed: the face has no ▲. Its base a pixel over the
		# header's baseline, its right edge where the ▼'s is: four rows past
		# 100%; at 12 px the face's own ▼ upturned, five wide and three rows.
		var base := rect.position.y + 3.0 + float(f["ascent"]) - 1.0
		if float(f["scale"]) > 1.0:
			UiDraw.arrow(self, Vector2(rect.end.x - 8.0 - 4.0, base - 2.0), "UP", INK_FAINT, 4)
		else:
			UiDraw.arrow(self, Vector2(rect.end.x - 8.0 - 4.0, base - 1.0), "UP", INK_FAINT, 3)


func _verb(id: String) -> String:
	return String(panel.verb_words(id)) if panel.has_method("verb_words") else id


func _placed_in(slot_id: String) -> Array:
	if panel.board == null or not panel.board.has_method("snapshot"):
		return []
	var placements: Dictionary = (panel.board.snapshot() as Dictionary).get("placements", {})
	return placements.get(slot_id, [])


func _placed_relations() -> Array:
	if panel.board == null or not panel.board.has_method("snapshot"):
		return []
	return (panel.board.snapshot() as Dictionary).get("relations", [])


func _relation_key(relation: Dictionary) -> String:
	return "%s|%s|%s" % [relation.get("from", ""), relation.get("relation", ""), relation.get("to", "")]


func _placed_relation_keys() -> Array[String]:
	var keys: Array[String] = []
	for entry in _placed_relations():
		keys.append(_relation_key(entry as Dictionary))
	return keys


## Which icon an entry wears: its board type, or for evidence the kind of
## source it was found in.
func icon_kind(node_id: String) -> String:
	var node: Dictionary = panel.node_definitions.get(node_id, {})
	var clue: Dictionary = panel.clue_definitions.get(String(node.get("evidence_id", "")), {})
	var source: Dictionary = clue.get("source", {})
	return EvidenceIcon.kind_for(String(node.get("type", "")), String(source.get("kind", "")))


func _draw_icon(node_id: String, at: Vector2, tint: Color) -> void:
	draw_texture_rect_region(EvidenceIcon.SHEET, Rect2(at, Vector2(ICON, ICON)),
		EvidenceIcon.region(icon_kind(node_id)), tint)


func _title_of(node_id: String) -> String:
	var definition: Dictionary = panel.node_definitions.get(node_id, {})
	return String(definition.get("label", definition.get("title", node_id)))
