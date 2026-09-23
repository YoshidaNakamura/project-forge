extends Control

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")

## The front door's menu, drawn as a menu.
##
## Before this the title offered a keyboard cheat sheet - three lines of
## "PRESS X TO". A player should be able to arrive, look at what is on offer,
## and choose it without first reading a manual. The entries live in
## title_screen.gd; this layer only draws them, the same card language the
## case board and the filing screen speak.

## Fixed anchors, because the scene around this layer is fixed: the rule
## sits at y=158 and the footer starts at y=312. The menu lives strictly
## between them, the key hint under it, and the rows shrink to fit rather
## than growing into either - five entries (continue, new game, three
## replays) is the most it can hold: 180 + 5 x 20 = 280, hint at 298.
const MENU_TOP := 180.0
const MENU_ROOM := 100.0
const ROW_MAX := 22.0
const ROW_MIN := 16.0
const HINT_Y := 298.0
const CARD_W := 300.0
const PLATE := Color(0.02, 0.03, 0.05, 0.62)

const INK := Color(0.88, 0.90, 0.93)
const INK_DIM := Color(0.50, 0.57, 0.64)
const INK_FAINT := Color(0.34, 0.40, 0.47)
const AMBER := Color(0.95, 0.72, 0.36)
const CARD_FILL := Color(0.09, 0.12, 0.17, 0.82)
const CARD_EDGE := Color(0.28, 0.34, 0.43)

## Untyped Node: the owner of `entries` is the TitleScreen CanvasLayer, not a
## Control - a typed Control here fails at _ready and the menu never draws.
var panel: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(InputGlyphs.GROUP)
	_find_panel()


func refresh_glyphs() -> void:
	queue_redraw()


func _find_panel() -> void:
	panel = get_parent()
	while panel != null and not "entries" in panel:
		panel = panel.get_parent()


## Where the credits hint sits: the screen's lower right corner, out of the
## menu's way. A click there opens the credits, as C does.
const CREDITS_HINT := Rect2(560, 338, 72, 16)


func credits_hint_at(point: Vector2) -> bool:
	var local := point - (global_position if is_inside_tree() else position)
	return CREDITS_HINT.has_point(local)


## Which entry a point in the title layer's coordinates is over, or -1. The
## same geometry _draw lays out: a web player's first move is a click, and a
## menu that ignores it reads as broken.
func row_at(point: Vector2) -> int:
	if panel == null:
		_find_panel()
	if panel == null or not "entries" in panel:
		return -1
	var entries: Array = panel.entries
	if entries.is_empty():
		return -1
	var row_h: float = clampf(MENU_ROOM / float(entries.size()), ROW_MIN, ROW_MAX)
	# Before the first layout pass (a headless harness) the rect is empty; the
	# menu is authored full-screen on the 640-wide canvas.
	var width := size.x if size.x > 0.0 else 640.0
	var left := (width - CARD_W) / 2.0
	var local := point - (global_position if is_inside_tree() else position)
	for i in entries.size():
		if Rect2(left, MENU_TOP + i * row_h, CARD_W, row_h - 3.0).has_point(local):
			return i
	return -1


func _draw() -> void:
	if panel == null or not "entries" in panel:
		return
	var entries: Array = panel.entries
	if entries.is_empty():
		return
	var font := get_theme_default_font()
	var row_h: float = clampf(MENU_ROOM / float(entries.size()), ROW_MIN, ROW_MAX)
	var left := (size.x - CARD_W) / 2.0
	# A quiet plate under the whole menu: the art behind is busy, the choices
	# must not have to compete with it.
	draw_rect(Rect2(left - 12.0, MENU_TOP - 8.0, CARD_W + 24.0, entries.size() * row_h + 13.0), PLATE)
	# The credits: a keycap and a word, quiet in the corner.
	var cap := Rect2(CREDITS_HINT.position + Vector2(4, 2), Vector2(13, 12))
	draw_rect(Rect2(cap.position + Vector2(0, 2), cap.size), Color(0.02, 0.03, 0.05))
	draw_rect(cap, Color(0.09, 0.11, 0.15))
	draw_rect(cap, Color(0.40, 0.46, 0.55), false, 1.0)
	draw_string(font, Vector2(cap.position.x, cap.position.y + 10.0), InputGlyphs.key("C"),
		HORIZONTAL_ALIGNMENT_CENTER, cap.size.x, 12, INK)
	draw_string(font, Vector2(cap.end.x + 4.0, cap.position.y + 10.0), "credits",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_FAINT)
	# The keys still work; say so once, quietly, as keycaps like every other
	# screen's - and a click works too.
	var how := "UP/DOWN choose · ENTER confirm" + ("" if InputGlyphs.pad else " · or click")
	KeyHintRow.draw_line_of_keys(self, font, how, Rect2(left, HINT_Y - 11.0, CARD_W, 14.0), 12, INK_FAINT)
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var chosen: bool = int(panel.selected) == i
		var rect := Rect2(left, MENU_TOP + i * row_h, CARD_W, row_h - 3.0)
		var baseline: float = rect.position.y + rect.size.y * 0.74
		if chosen:
			draw_rect(rect, CARD_FILL)
			draw_rect(rect, AMBER, false, 1.0)
			draw_string(font, Vector2(rect.position.x + 8.0, baseline), ">",
				HORIZONTAL_ALIGNMENT_LEFT, 12.0, 12, AMBER)
		var label := String(entry.get("label", ""))
		draw_string(font, Vector2(rect.position.x + 22.0, baseline), label,
			HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 30.0, 12, INK if chosen else INK_DIM)
		var note := String(entry.get("note", ""))
		if not note.is_empty():
			draw_string(font, Vector2(rect.position.x + 8.0, baseline), note,
				HORIZONTAL_ALIGNMENT_RIGHT, CARD_W - 16.0, 12,
				INK_FAINT if chosen else Color(INK_FAINT, 0.7))
