extends Control

## The four doors, all in view.
##
## The decision used to be a carousel of one: a player saw a single option at
## a time and learned there was a locked door only by scrolling onto it. Now
## every option stands in a row as a card - numbered, the pick raised and lit,
## the gated one rust-coloured with a padlock - and the labels beneath read
## out the pick in full. final_choice.gd keeps the choices, the index and the
## commit; this layer only paints.

const INK := Color(0.878, 0.902, 0.929)
const DIM := Color(0.50, 0.57, 0.64)
const FAINT := Color(0.30, 0.36, 0.44)
const AMBER := Color(0.95, 0.72, 0.36)
const RUST := Color(0.78, 0.46, 0.36)
const CARD_FILL := Color(0.035, 0.05, 0.08, 0.94)
const PICK_FILL := Color(0.14, 0.11, 0.07, 0.97)
const LOCK_FILL := Color(0.10, 0.06, 0.05, 0.94)
const EDGE := Color(0.22, 0.27, 0.35)

const ROW_TOP := 100.0
const CARD_H := 70.0
const GAP := 8.0
const MARGIN := 16.0
const LIFT := 5.0

var panel: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = owner if owner != null else get_parent().get_parent()


func _draw() -> void:
	if panel == null or not "choices" in panel:
		return
	var choices: Array = panel.choices
	if choices.is_empty():
		return
	var font := get_theme_default_font()
	var count := choices.size()
	var card_w := (size.x - MARGIN * 2.0 - GAP * (count - 1)) / count
	var pick := wrapi(int(panel.index), 0, count)
	for i in count:
		var choice: Dictionary = choices[i]
		var chosen := i == pick
		var locked := bool(choice.get("locked", false))
		var rect := Rect2(MARGIN + i * (card_w + GAP), ROW_TOP - (LIFT if chosen else 0.0), card_w, CARD_H)
		var edge := (RUST if locked else AMBER) if chosen else (Color(RUST, 0.55) if locked else EDGE)
		draw_rect(rect, PICK_FILL if chosen and not locked else (LOCK_FILL if locked else CARD_FILL))
		draw_rect(rect, edge, false, 2.0 if chosen else 1.0)
		# The number, top left; the padlock, top right, on the gated door.
		draw_string(font, rect.position + Vector2(8.0, 13.0), str(i + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, (RUST if locked else AMBER) if chosen else FAINT)
		if locked:
			_padlock(rect.position + Vector2(rect.size.x - 16.0, 5.0), RUST if chosen else Color(RUST, 0.7))
		var tint := (RUST if locked else INK) if chosen else (Color(RUST, 0.7) if locked else DIM)
		draw_multiline_string(font, rect.position + Vector2(8.0, 30.0), String(choice.get("label", "")),
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16.0, 12, 3, tint)
		if locked:
			draw_string(font, rect.position + Vector2(0.0, rect.size.y - 6.0), "LOCKED",
				HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 8.0, 12, Color(RUST, 0.85))
		if chosen:
			# A notch under the lifted card pointing at the detail below.
			var mid := rect.position.x + rect.size.x / 2.0
			var y := rect.end.y + 3.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(mid - 5.0, y), Vector2(mid + 5.0, y), Vector2(mid, y + 5.0),
			]), RUST if locked else AMBER)


## A small padlock: shackle over a body with a keyhole.
func _padlock(at: Vector2, color: Color) -> void:
	draw_rect(Rect2(at + Vector2(1, 5), Vector2(9, 7)), color)
	draw_rect(Rect2(at + Vector2(2, 1), Vector2(1, 5)), color)
	draw_rect(Rect2(at + Vector2(8, 1), Vector2(1, 5)), color)
	draw_rect(Rect2(at + Vector2(2, 0), Vector2(7, 1)), color)
	draw_rect(Rect2(at + Vector2(5, 7), Vector2(1, 3)), Color(0.06, 0.04, 0.03))
