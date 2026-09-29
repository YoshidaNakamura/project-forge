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
## EvidenceIcon's sheet: 10x10 each, white, tinted with the row's ink.
const ICON := EvidenceIcon.SIZE
## What an icon adds to a row's text inset.
const ICON_STEP := 14.0

var panel: Control
var _wide: Font


func _ready() -> void:
	panel = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		_wide = load("res://assets/fonts/forge_pixel_wide.tres")


func _draw() -> void:
	if panel == null or not "focus_order" in panel:
		return
	var order: Array = panel.focus_order
	if order.is_empty():
		return
	var font := get_theme_default_font()
	var focus := String(order[wrapi(int(panel.focus_index), 0, order.size())])
	_draw_tabs(font, order, focus)
	_draw_prompt(font, focus)
	_draw_case(font, focus)
	_draw_offers(font, focus)
	draw_line(Vector2(12, 204), Vector2(628, 204), PANE_EDGE, 1.0)


# --- tabs -------------------------------------------------------------------

func _draw_tabs(font: Font, order: Array, focus: String) -> void:
	var x := 12.0
	for entry in order:
		var id := String(entry)
		var name := _tab_name(id)
		var price := _tab_price(id)
		var name_w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var price_w := 0.0 if price.is_empty() else font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 6.0
		var rect := Rect2(x, TABS_Y, name_w + price_w + 14.0, TAB_H)
		var on := id == focus
		draw_rect(rect, FOCUS_FILL if on else TAB_FILL)
		UiDraw.frame(self, rect, FOCUS if on else PANE_EDGE)
		if on:
			draw_rect(Rect2(rect.position.x, rect.position.y, MARK, rect.size.y), FOCUS)
		var base := rect.position.y + 11.0
		draw_string(font, Vector2(rect.position.x + 7.0, base), name,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FOCUS if on else INK_DIM)
		if not price.is_empty():
			draw_string(font, Vector2(rect.position.x + 7.0 + name_w + 6.0, base), price,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, _price_color(id))
		x += rect.size.x + 5.0


func _tab_name(id: String) -> String:
	match id:
		"report":
			return "FILE"
		"relations":
			return "CONNECTIONS"
	return id.to_upper()


func _tab_price(id: String) -> String:
	if id == "relations":
		return str(_placed_relations().size())
	if id == "report":
		return ""
	var minimum := int(panel.slot_minimums.get(id, 0))
	if minimum <= 0:
		return ""
	return "%d/%d" % [_valid_in(id), minimum]


func _price_color(id: String) -> Color:
	if id == "relations":
		return INK if _placed_relations().size() > 0 else INK_FAINT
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


## The tag beside a pinned entry: PINNED for evidence; for a person or a
## place, which the gate does not count, what it is.
func _pinned_tag(node_id: String) -> String:
	var node: Dictionary = panel.node_definitions.get(node_id, {})
	if String(node.get("evidence_id", "")).is_empty():
		return "named — not evidence"
	return "PINNED"


func _draw_prompt(font: Font, focus: String) -> void:
	var text := String(panel.slot_prompts.get(focus, ""))
	if focus == "relations":
		text = "How do the pieces connect?"
	elif focus == "report":
		text = "File when every slot holds. A filed report cannot be revised."
	draw_string(font, Vector2(12, PROMPT_Y), text, HORIZONTAL_ALIGNMENT_LEFT, 616, 12, INK_DIM)


# --- left: the case as built ------------------------------------------------

func _draw_case(font: Font, focus: String) -> void:
	_pane(LEFT_PANE)
	var y := _pane_header(LEFT_PANE, "THE CASE")
	var limit := LEFT_PANE.end.y - 4.0
	for slot in panel.slot_order:
		var id := String(slot)
		if y > limit:
			break
		var on := id == focus
		if on:
			draw_rect(Rect2(LEFT_PANE.position.x + 1, y - 10.0, MARK, ROW), FOCUS)
		draw_string(font, Vector2(LEFT_PANE.position.x + 9.0, y), id.to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, VALUE_X - 12.0, 12, FOCUS if on else INK_FAINT)
		var pinned := _placed_in(id)
		if pinned.is_empty():
			draw_string(font, Vector2(LEFT_PANE.position.x + VALUE_X, y), "—",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_FAINT)
			y += ROW
			continue
		for node_id in pinned:
			if y > limit:
				break
			_draw_icon(String(node_id), Vector2(LEFT_PANE.position.x + VALUE_X, y - 9.0), INK_DIM)
			# A person or a place on a slot is named there, not counted: DIM.
			var counts := _pinned_tag(String(node_id)) == "PINNED"
			draw_string(font, Vector2(LEFT_PANE.position.x + VALUE_X + ICON_STEP, y), _title_of(String(node_id)),
				HORIZONTAL_ALIGNMENT_LEFT, LEFT_PANE.size.x - VALUE_X - ICON_STEP - 8.0, 12, INK if counts else INK_DIM)
			y += ROW
	if y <= limit:
		var made := _placed_relations().size()
		var on := focus == "relations"
		if on:
			draw_rect(Rect2(LEFT_PANE.position.x + 1, y - 10.0, MARK, ROW), FOCUS)
		draw_string(font, Vector2(LEFT_PANE.position.x + 9.0, y), "CONNECTIONS",
			HORIZONTAL_ALIGNMENT_LEFT, VALUE_X - 12.0, 12, FOCUS if on else INK_FAINT)
		draw_string(font, Vector2(LEFT_PANE.position.x + VALUE_X, y),
			"%d made" % made if made > 0 else "—",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK if made > 0 else INK_FAINT)


# --- right: what could go in the focused tab ---------------------------------

func _draw_offers(font: Font, focus: String) -> void:
	_pane(RIGHT_PANE)
	if focus == "report":
		_draw_file(font)
		return
	if focus == "relations":
		_draw_relation_offers(font)
		return
	var y := _pane_header(RIGHT_PANE, "EVIDENCE")
	# Only what the focused slot takes (case_board._offered_nodes).
	var options: Array = panel._offered_nodes(focus) if panel.has_method("_offered_nodes") else panel._available_nodes()
	if options.is_empty():
		draw_string(font, Vector2(RIGHT_PANE.position.x + 9.0, y), "Nothing gathered yet.",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_FAINT)
		return
	var pick := wrapi(int(panel.option_index), 0, options.size())
	var fits := maxi(1, int((RIGHT_PANE.end.y - y + 10.0) / ROW))
	var first := clampi(pick - fits / 2, 0, maxi(0, options.size() - fits))
	var pinned := _placed_in(focus)
	for i in range(first, mini(options.size(), first + fits)):
		var node_id := String(options[i])
		var chosen := i == pick
		if chosen:
			draw_rect(Rect2(RIGHT_PANE.position.x + 1, y - 10.0, RIGHT_PANE.size.x - 2, ROW), FOCUS_FILL)
			draw_rect(Rect2(RIGHT_PANE.position.x + 1, y - 10.0, MARK, ROW), FOCUS)
			draw_string(font, Vector2(RIGHT_PANE.position.x + 7.0, y), "▸",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FOCUS)
		var is_pinned: bool = node_id in pinned
		var tag := _pinned_tag(node_id) if is_pinned else ""
		var counts := tag == "PINNED"
		_draw_icon(node_id, Vector2(RIGHT_PANE.position.x + 18.0, y - 9.0),
			FOCUS if chosen else (INK if is_pinned else INK_FAINT))
		# The title stops short of the tag, whichever tag it is.
		var title_limit := RIGHT_PANE.size.x - 64.0 - ICON_STEP
		if is_pinned:
			var tag_w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			title_limit = minf(title_limit, RIGHT_PANE.size.x - 8.0 - tag_w - 6.0 - 18.0 - ICON_STEP)
		draw_string(font, Vector2(RIGHT_PANE.position.x + 18.0 + ICON_STEP, y), _title_of(node_id),
			HORIZONTAL_ALIGNMENT_LEFT, title_limit, 12,
			INK if chosen or (is_pinned and counts) else INK_DIM)
		if is_pinned:
			draw_string(font, Vector2(RIGHT_PANE.position.x, y), tag,
				HORIZONTAL_ALIGNMENT_RIGHT, RIGHT_PANE.size.x - 8.0, 12, GREEN if counts else INK_DIM)
		y += ROW
	if first + fits < options.size():
		_more_mark(font, RIGHT_PANE)


func _draw_relation_offers(font: Font) -> void:
	var y := _pane_header(RIGHT_PANE, "CONNECTIONS")
	var options: Array = panel._available_relations()
	if options.is_empty():
		draw_string(font, Vector2(RIGHT_PANE.position.x + 9.0, y), "Gather both ends of a link first.",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_FAINT)
		return
	var pick := wrapi(int(panel.option_index), 0, options.size())
	var fits := maxi(1, int((RIGHT_PANE.end.y - y + 10.0) / (ROW * 2.0)))
	var first := clampi(pick - fits / 2, 0, maxi(0, options.size() - fits))
	var made := _placed_relation_keys()
	for i in range(first, mini(options.size(), first + fits)):
		var relation: Dictionary = options[i]
		var chosen := i == pick
		if chosen:
			draw_rect(Rect2(RIGHT_PANE.position.x + 1, y - 10.0, RIGHT_PANE.size.x - 2, ROW * 2.0), FOCUS_FILL)
			draw_rect(Rect2(RIGHT_PANE.position.x + 1, y - 10.0, MARK, ROW * 2.0), FOCUS)
			draw_string(font, Vector2(RIGHT_PANE.position.x + 7.0, y), "▸",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FOCUS)
		var tint := INK if chosen else INK_DIM
		draw_string(font, Vector2(RIGHT_PANE.position.x + 18.0, y), _title_of(String(relation.get("from", ""))),
			HORIZONTAL_ALIGNMENT_LEFT, RIGHT_PANE.size.x - 64.0, 12, tint)
		draw_string(font, Vector2(RIGHT_PANE.position.x + 26.0, y + ROW),
			"%s  %s" % [_verb(String(relation.get("relation", ""))), _title_of(String(relation.get("to", "")))],
			HORIZONTAL_ALIGNMENT_LEFT, RIGHT_PANE.size.x - 34.0, 12, INK if chosen else INK_FAINT)
		if _relation_key(relation) in made:
			draw_string(font, Vector2(RIGHT_PANE.position.x, y), "MADE",
				HORIZONTAL_ALIGNMENT_RIGHT, RIGHT_PANE.size.x - 8.0, 12, GREEN)
		y += ROW * 2.0
	if first + fits < options.size():
		_more_mark(font, RIGHT_PANE)


## The FILE pane: each slot by the gate's count, "short" a quiet DIM (nothing
## is lost by it), and the call as keycaps like every other hint. Whether any
## conclusion would file, and if none the shift's next step, is Main's one
## readiness source (case_board.filing_readiness), so this pane and the
## report never disagree. Opening the report spends nothing, so no amber:
## the frame goes OK-green when the case holds.
const FILE_OPEN := "ENTER open the report"
const FILE_REVIEW := "ENTER review — it cannot be filed yet"


func _draw_file(font: Font) -> void:
	var y := _pane_header(RIGHT_PANE, "FILE THE REPORT")
	for slot in panel.slot_order:
		var id := String(slot)
		var minimum := int(panel.slot_minimums.get(id, 0))
		var have := _valid_in(id)
		var holds := have >= minimum
		draw_string(font, Vector2(RIGHT_PANE.position.x + 9.0, y), id.to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_DIM)
		draw_string(font, Vector2(RIGHT_PANE.position.x + VALUE_X, y),
			"%d / %d  %s" % [have, minimum, "holds" if holds else "short"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GREEN if holds else INK_DIM)
		y += ROW
	y += 6.0
	var filing: Dictionary = panel.filing_readiness() if panel.has_method("filing_readiness") else {}
	var ready := bool(filing.get("ok", false))
	var box := Rect2(RIGHT_PANE.position.x + 8.0, y - 10.0, RIGHT_PANE.size.x - 16.0, 17.0)
	draw_rect(box, PICK_FILL)
	UiDraw.frame(self, box, GREEN if ready else PANE_EDGE)
	KeyHintRow.draw_line_of_keys(self, font, FILE_OPEN if ready else FILE_REVIEW, box, 12, INK_DIM)
	var step := String(filing.get("step", ""))
	if not ready and not step.is_empty():
		draw_string(font, Vector2(RIGHT_PANE.position.x + 9.0, y + 22.0), "next: %s" % step,
			HORIZONTAL_ALIGNMENT_LEFT, RIGHT_PANE.size.x - 18.0, 12, INK_DIM)


# --- furniture ----------------------------------------------------------------

func _pane(rect: Rect2) -> void:
	draw_rect(rect, PANE_FILL)
	UiDraw.frame(self, rect, PANE_EDGE)


func _pane_header(rect: Rect2, text: String) -> float:
	var font: Font = _wide if _wide != null else get_theme_default_font()
	draw_string(font, Vector2(rect.position.x + 9.0, rect.position.y + 12.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_FAINT)
	draw_line(Vector2(rect.position.x + 8.0, rect.position.y + 16.0),
		Vector2(rect.end.x - 8.0, rect.position.y + 16.0), Color(PANE_EDGE, 0.7), 1.0)
	return rect.position.y + HEADER + 11.0


func _more_mark(font: Font, rect: Rect2) -> void:
	draw_string(font, Vector2(rect.position.x, rect.end.y - 2.0), "▼",
		HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 8.0, 12, INK_FAINT)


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
