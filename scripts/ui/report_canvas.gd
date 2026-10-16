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
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
## A conclusion's words wrap at MEASURE canvas px (studio review round 2,
## R2-08): a line the eye can take in one pass.
const MEASURE := 440.0
## How to choose, as keycaps like every other screen's.
const CHOOSE := "UP/DOWN choose · ESC back"
## Filed (studio review round 3, R3-08): FILED in wide caps in a 1-px box
## of the cost's amber, on the chosen card, for the moment the panel holds
## before it goes - the one press that spent the shift, stamped.
const FILED := "FILED"
const STAMP_PAD := 6.0
const STAMP_H := 18.0

var panel: Control


func _ready() -> void:
	panel = get_parent() as Control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(InputGlyphs.GROUP)


## The header's keycaps follow the device in hand, like every other row's.
func refresh_glyphs() -> void:
	queue_redraw()


## The keys the header names: how to choose and how to back out - none while
## the FILED stamp stands, when the panel takes no key (R4: they stood over
## the stamp for its whole hold).
func header_keys() -> String:
	if panel != null and panel.has_method("filed") and bool(panel.filed()):
		return ""
	return CHOOSE


func _draw() -> void:
	if panel == null or not "hypotheses" in panel:
		return
	var font := get_theme_default_font()
	# The filing bar: full width, lit edge - the one irreversible press on
	# this screen gets the plate the keycap row sits on.
	# Amber only over a conclusion the record would take: with nothing chosen,
	# or one it refuses, nothing will be spent and the bar is a quiet note.
	var can_file: bool = not panel.has_method("can_file") or panel.can_file()
	var submit := (panel as Node).get_node_or_null("Submit") as Control
	if submit != null:
		var bar := Rect2(submit.position, submit.size)
		draw_rect(bar, CARD_FILL)
		UiDraw.frame(self, bar, AMBER if can_file else EDGE)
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
	# Measured from CHOOSE either way, so "1 of 3" stays put as the keys go.
	var keys_w := ceilf(KeyHintRow.line_width(font, CHOOSE, 12))
	var keys := header_keys()
	if not keys.is_empty():
		KeyHintRow.draw_line_of_keys(self, font, keys, Rect2(624.0 - keys_w, y - 11.0, keys_w, 14.0), 12, INK_DIM)
	# No card is focused until the player picks one (R3-01).
	var pick: int = -1 if int(panel.selected_index) < 0 else wrapi(int(panel.selected_index), 0, count)
	var where := "%d of %d" % [pick + 1, count] if pick >= 0 else "none chosen"
	var where_w := font.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(624.0 - keys_w - 14.0 - where_w, y), where,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_DIM)
	y += 8.0
	for i in count:
		var text := String(panel.hypotheses[i].get("label", ""))
		var chosen := i == pick
		var body := font.get_multiline_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, MEASURE, 12, 3
		)
		var height: float = body.y + 18.0
		var rect := Rect2(16, y, 608, height)
		draw_rect(rect, CARD_FILL if chosen else CARD_FILL_DIM)
		UiDraw.frame(self, rect, UiPalette.FOCUS if chosen else EDGE)
		if chosen:
			# The focused conclusion (studio review, UI-01): near-white, its
			# marker at the left; the amber is the filing bar's.
			draw_rect(Rect2(rect.position.x, rect.position.y, UiPalette.FOCUS_MARKER, rect.size.y), UiPalette.FOCUS)
			draw_string(font, Vector2(rect.position.x + 9, y + 22), "▸",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiPalette.FOCUS)
		draw_multiline_string(font, Vector2(rect.position.x + 24, y + 22), text,
			HORIZONTAL_ALIGNMENT_LEFT, MEASURE, 12, 3,
			INK if chosen else INK_DIM)
		if chosen and panel.has_method("filed") and panel.filed():
			_stamp(rect, font)
		y += height + 8.0


## The FILED stamp at the card's right end, vertically centred, clear of
## the words (which wrap at MEASURE from the card's left).
func _stamp(card: Rect2, font: Font) -> void:
	var face: Font = font
	if ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		face = load("res://assets/fonts/forge_pixel_wide.tres")
	var width := ceilf(face.get_string_size(FILED, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
	var box := Rect2(
		card.end.x - 12.0 - width - STAMP_PAD * 2.0,
		card.position.y + floorf((card.size.y - STAMP_H) / 2.0),
		width + STAMP_PAD * 2.0, STAMP_H
	)
	draw_rect(box, CARD_FILL)
	UiDraw.frame(self, box, AMBER)
	draw_string(face, Vector2(box.position.x + STAMP_PAD, box.position.y + 13.0), FILED,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AMBER)
