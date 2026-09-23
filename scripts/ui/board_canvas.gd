extends Control

## The case board, drawn as a board.
##
## The logic panel (case_board.gd) keeps its whole state machine and its
## text labels - tests read those. This layer only LOOKS: five columns for
## the focus ring, placed evidence as pinned cards, available options as
## ghost cards under the focused column, the current pick bracketed. Redrawn
## once per _refresh(), never per frame.

const COL_TOP := 34.0
const COL_HEIGHT := 138.0
const CARD_H := 20.0
const GHOST_LIMIT := 3

const INK_DIM := Color(0.45, 0.52, 0.60)
const INK := Color(0.82, 0.87, 0.91)
const INK_FAINT := Color(0.30, 0.36, 0.44)
const AMBER := Color(0.95, 0.66, 0.23)
const CYAN := Color(0.16, 0.84, 0.82)
const COL_FILL := Color(0.045, 0.065, 0.105)
const COL_FILL_FOCUS := Color(0.075, 0.10, 0.15)
const EDGE := Color(0.20, 0.25, 0.33)
const CARD_FILL := Color(0.115, 0.15, 0.215)
const CARD_EDGE := Color(0.30, 0.37, 0.48)

var panel: Control


func _ready() -> void:
	panel = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if panel == null or not "focus_order" in panel:
		return
	var order: Array = panel.focus_order
	if order.is_empty():
		return
	var font := get_theme_default_font()
	var count := order.size()
	var gap := 8.0
	var width := (size.x - 24.0 - gap * (count - 1)) / count
	for i in count:
		_draw_column(font, i, Rect2(12.0 + i * (width + gap), COL_TOP, width, COL_HEIGHT))
	draw_line(Vector2(12, COL_TOP + COL_HEIGHT + 6.0), Vector2(size.x - 12, COL_TOP + COL_HEIGHT + 6.0), EDGE, 1.0)


func _draw_column(font: Font, index: int, rect: Rect2) -> void:
	var focus_id := String(panel.focus_order[index])
	var focused: bool = panel.focus_index == index
	draw_rect(rect, COL_FILL_FOCUS if focused else COL_FILL)
	draw_rect(rect, AMBER if focused else EDGE, false, 2.0 if focused else 1.0)

	var x := rect.position.x + 6.0
	var y := rect.position.y + 14.0
	var inner := rect.size.x - 12.0

	# Heading: the slot's name, and its price where it has one.
	var heading := focus_id.to_upper()
	if focus_id == "report":
		heading = "FILE"
	draw_string(font, Vector2(x, y), heading, HORIZONTAL_ALIGNMENT_LEFT, inner, 12,
		AMBER if focused else INK_DIM)
	var minimum := int(panel.slot_minimums.get(focus_id, 0)) if "slot_minimums" in panel else 0
	var placed := _placed_in(focus_id)
	if minimum > 0:
		var price := "%d/%d" % [placed.size(), minimum]
		draw_string(font, Vector2(x, y), price, HORIZONTAL_ALIGNMENT_RIGHT, inner, 12,
			INK if placed.size() >= minimum else INK_DIM)
	y += 5.0
	draw_line(Vector2(x, y), Vector2(x + inner, y), EDGE, 1.0)
	y += 6.0

	# Placed cards - the case as built.
	if focus_id == "report":
		y = _draw_card(font, x, y, inner, "FILE THE REPORT", focused, true)
		draw_string(font, Vector2(x, y + 10.0), "when the slots hold",
			HORIZONTAL_ALIGNMENT_LEFT, inner, 12, INK_FAINT)
		return
	if focus_id == "relations":
		for relation in _placed_relations():
			y = _draw_card(font, x, y, inner, relation, false, true)
	else:
		for node_id in placed:
			y = _draw_card(font, x, y, inner, _title_of(String(node_id)), false, true)
	if placed.is_empty() and focus_id != "relations":
		draw_rect(Rect2(x, y, inner, CARD_H), Color(0, 0, 0, 0))
		draw_rect(Rect2(x, y, inner, CARD_H), INK_FAINT, false, 1.0)
		draw_string(font, Vector2(x + 4.0, y + 14.0), "empty",
			HORIZONTAL_ALIGNMENT_LEFT, inner - 8.0, 12, INK_FAINT)
		y += CARD_H + 4.0

	# The focused column also offers what could go here next.
	if not focused:
		return
	y += 4.0
	draw_line(Vector2(x, y), Vector2(x + inner, y), Color(EDGE, 0.6), 1.0)
	y += 8.0
	var options := _options_for(focus_id)
	if options.is_empty():
		draw_string(font, Vector2(x, y + 8.0), "nothing to add",
			HORIZONTAL_ALIGNMENT_LEFT, inner, 12, INK_FAINT)
		return
	var pick := wrapi(panel.option_index, 0, options.size())
	var first := clampi(pick - 2, 0, maxi(0, options.size() - GHOST_LIMIT))
	for offset in mini(GHOST_LIMIT, options.size()):
		var i := first + offset
		if i >= options.size():
			break
		var chosen := i == pick
		if rect.position.y + COL_HEIGHT - y < CARD_H:
			break
		y = _draw_ghost(font, x, y, inner, String(options[i]), chosen)


func _draw_card(font: Font, x: float, y: float, w: float, text: String, bright: bool, pinned: bool) -> float:
	draw_rect(Rect2(x, y, w, CARD_H), CARD_FILL)
	draw_rect(Rect2(x, y, w, CARD_H), AMBER if bright else CARD_EDGE, false, 1.0)
	if pinned:
		draw_circle(Vector2(x + 4.0, y + 4.0), 1.6, AMBER)
	draw_string(font, Vector2(x + 8.0, y + 14.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, w - 12.0, 12, INK)
	return y + CARD_H + 4.0


func _draw_ghost(font: Font, x: float, y: float, w: float, text: String, chosen: bool) -> float:
	if chosen:
		draw_rect(Rect2(x, y, w, CARD_H), Color(CYAN, 0.12))
		draw_rect(Rect2(x, y, w, CARD_H), CYAN, false, 1.0)
	else:
		draw_rect(Rect2(x, y, w, CARD_H), Color(CARD_EDGE, 0.5), false, 1.0)
	draw_string(font, Vector2(x + 8.0, y + 14.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, w - 12.0, 12, CYAN if chosen else INK_DIM)
	return y + CARD_H + 4.0


func _placed_in(slot_id: String) -> Array:
	if panel.board == null or not panel.board.has_method("snapshot"):
		return []
	var placements: Dictionary = (panel.board.snapshot() as Dictionary).get("placements", {})
	return placements.get(slot_id, [])


func _placed_relations() -> Array[String]:
	var out: Array[String] = []
	if panel.board == null:
		return out
	for entry in (panel.board.snapshot() as Dictionary).get("relations", []):
		var relation: Dictionary = entry
		out.append("%s — %s" % [
			_title_of(String(relation.get("from", ""))).left(8),
			_title_of(String(relation.get("to", ""))).left(8),
		])
	return out


func _options_for(focus_id: String) -> Array[String]:
	var out: Array[String] = []
	if focus_id == "relations":
		for entry in panel._available_relations():
			var relation: Dictionary = entry
			out.append("%s > %s" % [
				_title_of(String(relation.get("from", ""))).left(9),
				_title_of(String(relation.get("to", ""))).left(9),
			])
	elif focus_id != "report":
		for node_id in panel._available_nodes():
			out.append(_title_of(String(node_id)))
	return out


func _title_of(node_id: String) -> String:
	var definition: Dictionary = panel.node_definitions.get(node_id, {})
	var title := String(definition.get("label", definition.get("title", node_id)))
	return title
