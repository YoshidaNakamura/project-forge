extends Control

## The filing screen, drawn as a stack of conclusions instead of a carousel
## paragraph. Pure look: report_panel.gd keeps its state, its labels keep
## their text for the tests, LEFT/RIGHT still turns selected_index.

const INK := UiPalette.INK
const INK_DIM := UiPalette.DIM
const AMBER := UiPalette.COST
const EDGE := Color(0.20, 0.25, 0.33)
const CARD_FILL := Color(0.115, 0.15, 0.215)
const CARD_FILL_DIM := Color(0.06, 0.08, 0.125)

var panel: Control


func _ready() -> void:
	panel = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if panel == null or not "hypotheses" in panel:
		return
	var font := get_theme_default_font()
	# The filing bar: full width, lit edge - the one irreversible press on
	# this screen gets the plate the keycap row sits on.
	var submit := (panel as Node).get_node_or_null("Submit") as Control
	if submit != null:
		var bar := Rect2(submit.position, submit.size)
		draw_rect(bar, CARD_FILL)
		UiDraw.frame(self, bar, AMBER)
	var y := 26.0
	if not String(panel.central_question).is_empty():
		draw_string(font, Vector2(16, y), String(panel.central_question),
			HORIZONTAL_ALIGNMENT_LEFT, 608, 12, INK_DIM)
		y += 22.0
	var count: int = panel.hypotheses.size()
	if count == 0:
		return
	draw_string(font, Vector2(16, y), "FILE ONE CONCLUSION",
		HORIZONTAL_ALIGNMENT_LEFT, 400, 12, UiPalette.HEAD)
	draw_string(font, Vector2(16, y), "%d of %d   UP / DOWN to choose" % [
		wrapi(panel.selected_index, 0, count) + 1, count,
	], HORIZONTAL_ALIGNMENT_RIGHT, 608, 12, INK_DIM)
	y += 8.0
	var pick := wrapi(panel.selected_index, 0, count)
	for i in count:
		var text := String(panel.hypotheses[i].get("label", ""))
		var chosen := i == pick
		var body := font.get_multiline_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, 572.0, 12, 3
		)
		var height: float = body.y + 18.0
		var rect := Rect2(16, y, 608, height)
		draw_rect(rect, CARD_FILL if chosen else CARD_FILL_DIM)
		UiDraw.frame(self, rect, UiPalette.FOCUS if chosen else EDGE)
		if chosen:
			# The focused conclusion (studio review, UI-01): near-white, its
			# marker at the left; the amber is the filing bar's.
			draw_rect(Rect2(rect.position.x, rect.position.y, UiPalette.FOCUS_MARKER, rect.size.y), UiPalette.FOCUS)
			draw_string(font, Vector2(rect.position.x + 8, y + 24), ">",
				HORIZONTAL_ALIGNMENT_LEFT, 12, 12, UiPalette.FOCUS)
		draw_multiline_string(font, Vector2(rect.position.x + 24, y + 22), text,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 36.0, 12, 3,
			INK if chosen else INK_DIM)
		y += height + 8.0
