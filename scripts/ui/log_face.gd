extends Control

## The face of the shift's own record.
##
## A line the log writes - what the auditor found at a fitting - stood with
## the portrait slot empty, and the sign-off check read the gap as an image
## that had failed to load (it comes up some twenty times a run). A record
## gets the face a record has, the way a recording gets a scope: a log sheet
## on the dark screen, its lines written in as the words come, a tick
## stamped when the entry is complete, and in its corner the case board's
## icon for what kind of thing the entry is about. Drawn on the interface's
## grid in the portrait frame; the dialogue panel shows it for the speaker
## "SHIFT LOG" (round 3 polish).

const SCREEN := Color(0.025, 0.035, 0.05)
const GRID := Color(0.10, 0.14, 0.18)
const SHEET := Color(0.10, 0.13, 0.18)
const SHEET_EDGE := UiPalette.EDGE
const RULE := Color(0.16, 0.20, 0.26)
const WRITTEN := Color(UiPalette.INK, 0.55)
const CLIP := UiPalette.HEAD
const STAMP := UiPalette.OK
const LABEL := UiPalette.DIM

## The sheet, inside the frame: its box, where the ruled lines start, their
## pitch and how many; each line's written length as a share of the width.
const SHEET_RECT := Rect2(18, 10, 44, 52)
const LINE_TOP := 28.0
const LINE_PITCH := 5.0
const LINES := 7
const LENGTHS := [0.92, 0.78, 0.96, 0.64, 0.88, 0.72, 0.5]

## Set by the dialogue panel: whether the words are still coming, how much of
## them is out (0..1), and the icon kind (EvidenceIcon.ORDER) of what the
## entry is about ("" draws none).
var writing := false
var progress := 1.0
var kind := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if is_visible_in_tree() and writing:
		queue_redraw()


func set_state(now_writing: bool, share: float, what: String) -> void:
	if now_writing == writing and is_equal_approx(share, progress) and what == kind:
		return
	writing = now_writing
	progress = clampf(share, 0.0, 1.0)
	kind = what
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SCREEN)
	for x in range(8, int(size.x), 16):
		draw_rect(Rect2(x, 4, 1, size.y - 8), GRID)
	for y in range(8, int(size.y), 16):
		draw_rect(Rect2(4, y, size.x - 8, 1), GRID)
	var sheet := SHEET_RECT
	draw_rect(sheet, SHEET)
	UiDraw.frame(self, sheet, SHEET_EDGE)
	# The clip across the top edge.
	draw_rect(Rect2(sheet.position.x + 14, sheet.position.y - 2, sheet.size.x - 28, 4), CLIP)
	draw_rect(Rect2(sheet.position.x + 16, sheet.position.y - 1, sheet.size.x - 32, 2), SCREEN)
	# The icon of what the entry is about, top right on the sheet.
	if not kind.is_empty():
		draw_texture_rect(EvidenceIcon.texture(kind),
			Rect2(sheet.end.x - EvidenceIcon.SIZE - 3, sheet.position.y + 5, EvidenceIcon.SIZE, EvidenceIcon.SIZE),
			false, UiPalette.FREE)
	# The ruled lines, written in as the words come out.
	var width := sheet.size.x - 10.0
	var written := progress * LINES
	for i in LINES:
		var at := Vector2(sheet.position.x + 5, LINE_TOP + i * LINE_PITCH)
		draw_rect(Rect2(at.x, at.y + 2, width, 1), RULE)
		var share := clampf(written - i, 0.0, 1.0) * float(LENGTHS[i % LENGTHS.size()])
		var length := floorf(width * share)
		if length >= 1.0:
			draw_rect(Rect2(at.x, at.y, length, 2), WRITTEN)
	# Stamped when the entry is complete: a tick in the done green.
	if not writing and progress >= 1.0:
		var tick := Vector2(sheet.end.x - 12, sheet.end.y - 10)
		for px in [Vector2(0, 3), Vector2(1, 4), Vector2(2, 5), Vector2(3, 4), Vector2(4, 3), Vector2(5, 2), Vector2(6, 1), Vector2(7, 0)]:
			draw_rect(Rect2(tick + px, Vector2(1, 2)), STAMP)
	draw_string(get_theme_default_font(), Vector2(0, size.y - 6), tr("SHIFT LOG"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, LABEL)
