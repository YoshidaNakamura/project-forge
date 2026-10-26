extends Control

const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")

## The front door's menu, drawn as a menu.
##
## Before this the title offered a keyboard cheat sheet - three lines of
## "PRESS X TO". A player should be able to arrive, look at what is on offer,
## and choose it without first reading a manual. The entries live in
## title_screen.gd; this layer only draws them, the same card language the
## case board and the filing screen speak.

## The menu stands in the title's left column (studio review, UI-01), under
## the wordmark and on the scrim, so the key art reads across the right
## sixty per cent: plain words, the focused one on a plate - near-white, its
## marker at the left - and an entry's note beside it only while it is
## focused ("erases your record" in the danger rust). Fixed anchors: the
## rule under the subtitle sits at y=149 and the footer at y=330; five
## entries (continue, new game, three replays) is the most the column
## holds: 160 + 5 x 22 = 270, the key hint at 298.
const MENU_LEFT := 36.0
const MENU_TOP := 160.0
const MENU_ROOM := 110.0
const ROW_MAX := 22.0
const ROW_MIN := 16.0
const HINT_Y := 298.0
const CARD_W := 232.0
const FOCUS_FILL := Color(0.10, 0.12, 0.16, 0.92)

const INK := UiPalette.INK
const INK_DIM := UiPalette.DIM
const INK_FAINT := UiPalette.FAINT
const AMBER := UiPalette.COST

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
## menu's way, its words on the footer's baseline (canvas y 341) and 36 px
## in from the edge. A click there opens the credits, as C does.
const CREDITS_HINT := Rect2(532, 329, 72, 16)
## The focus plate fades over its last FADE px in four ordered-dither steps,
## so it ends before the key art rather than on a hard edge in it.
const FADE := 16.0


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
	var left := MENU_LEFT
	var local := point - (global_position if is_inside_tree() else position)
	for i in entries.size():
		if Rect2(left, MENU_TOP + i * row_h, CARD_W, row_h - 3.0).has_point(local):
			return i
	return -1


## The focused row's plate: solid, then four dither steps over its last FADE
## px (a 2x2 ordered pattern at 3/4, 1/2, 1/4 of the texels).
func _focus_plate(rect: Rect2) -> void:
	var solid := Rect2(rect.position, Vector2(rect.size.x - FADE, rect.size.y))
	draw_rect(solid, FOCUS_FILL)
	var step_w := FADE / 4.0
	for step in 3:
		var x0 := solid.end.x + step * step_w
		for y in int(rect.size.y):
			for x in int(step_w):
				var px := int(x0) + x
				var py := int(rect.position.y) + y
				var cell := (px % 2) + 2 * (py % 2)
				if cell < 3 - step:
					draw_rect(Rect2(px, py, 1, 1), FOCUS_FILL)


func _draw() -> void:
	if panel == null or not "entries" in panel:
		return
	var entries: Array = panel.entries
	if entries.is_empty():
		return
	var font := get_theme_default_font()
	var row_h: float = clampf(MENU_ROOM / float(entries.size()), ROW_MIN, ROW_MAX)
	var left := MENU_LEFT
	# The credits: a keycap and a word, quiet in the corner.
	var cap := Rect2(CREDITS_HINT.position + Vector2(4, 2), Vector2(13, 12))
	UiDraw.draw_keycap(self, cap, InputGlyphs.key("C"), INK, false, font, 12)
	draw_string(font, Vector2(cap.end.x + 4.0, cap.position.y + 10.0), tr("credits"),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK_DIM)
	# The keys still work; say so once, quietly, as keycaps like every other
	# screen's - and a click works too. Left-aligned under the menu.
	var how := tr("UP/DOWN choose · ENTER confirm")
	var how_w := ceilf(KeyHintRow.line_width(font, how, 12))
	KeyHintRow.draw_line_of_keys(self, font, how, Rect2(left, HINT_Y - 11.0, how_w, 14.0), 12, INK_DIM)
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var chosen: bool = int(panel.selected) == i
		var rect := Rect2(left, floorf(MENU_TOP + i * row_h), CARD_W, floorf(row_h) - 3.0)
		var baseline: float = floorf(rect.position.y + rect.size.y * 0.74)
		if chosen:
			_focus_plate(rect)
			draw_rect(Rect2(rect.position, Vector2(UiPalette.FOCUS_MARKER, rect.size.y)), UiPalette.FOCUS)
		var label := String(entry.get("label", ""))
		var armed: bool = String(entry.get("action", "")) == "restart" and panel.has_method("erase_armed") \
			and bool(panel.erase_armed())
		if armed:
			# Asked once: say what the second press does, in the danger rust.
			draw_string(font, Vector2(rect.position.x + 12.0, baseline), tr("NEW GAME \u2014 again to erase your record"),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiPalette.DANGER)
			continue
		var replay_shift := -1
		if panel.has_method("replay_armed"):
			replay_shift = int(panel.replay_armed())
		var replay_armed: bool = String(entry.get("action", "")) == "replay" \
			and int(entry.get("index", -1)) == replay_shift
		if replay_armed:
			# A replay over a run in progress asks twice, like NEW GAME (QA, 21/10).
			draw_string(font, Vector2(rect.position.x + 12.0, baseline),
				tr("REPLAY SHIFT %d \u2014 again to erase your run") % (replay_shift + 1),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiPalette.DANGER)
			continue
		draw_string(font, Vector2(rect.position.x + 12.0, baseline), label,
			HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 20.0, 12, UiPalette.FOCUS if chosen else INK_DIM)
		var note := String(entry.get("note", ""))
		if chosen and not note.is_empty():
			var danger := String(entry.get("action", "")) == "restart"
			draw_string(font, Vector2(rect.position.x + 8.0, baseline), note,
				HORIZONTAL_ALIGNMENT_RIGHT, CARD_W - 16.0, 12, UiPalette.DANGER if danger else INK_DIM)
