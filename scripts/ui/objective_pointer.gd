extends Node2D

## An arrow at the screen's edge toward the next step's fitting, shown only
## while that fitting is off the screen (buyer-eye review, 08/11/2026: after
## shift one's briefing seal C-17 sat off-screen with nothing pointing at it,
## and a stranger walked the bay for minutes looking for it). On screen the
## room's warm hero light (Main._light_objectives) already marks the fitting,
## so the arrow keeps away; a panel or a line of dialogue holds it back.
##
## It lives on the HUD (a CanvasLayer) in screen pixels. Main sets
## target_world, the fitting's anchor in world space, and the viewport's own
## canvas transform - the room camera's - carries it onto the screen.
## The free cyan, not the cost's amber: walking there spends nothing (house
## rule, UiPalette). A double chevron, not a triangle: a lone white triangle
## read as the mouse cursor on the first capture.

## How far in from the screen's edges the arrow's tip stands, in screen px:
## below the HUD's top plates (the action gauge on the left, the duty list on
## the right, up to four lines) and above the key-hint band at the bottom.
const MARGIN_SIDE := 12.0
const MARGIN_TOP := 64.0
const MARGIN_BOTTOM := 30.0
## A target up to this many px past the edge still counts as on screen: the
## fitting itself, wider than its anchor, and its light show by then.
const SLACK := 8.0
## One chevron: arm length along and across the direction, stroke width,
## and the gap to the second chevron behind it.
const LENGTH := 6.0
const HALF_WIDTH := 7.0
const STROKE := 2.0
const GAP := 6.0
const INK := Color(UiPalette.FREE, 0.95)
const KEYLINE := Color(0.03, 0.04, 0.07, 0.85)
## The arrow's breath along its own direction, px and seconds; none on the
## steady camera.
const BOB_PX := 2.0
const BOB_PERIOD := 1.2

var target_world := Vector2.INF
## True while a panel or a line of dialogue is up.
var hold := false
var steady := false
var _place := {"visible": false, "pos": Vector2.ZERO, "angle": 0.0}
var _clock := 0.0


## Where the arrow goes for a target at `target` in screen space, inside
## `view`: {visible, pos, angle}. Off the screen, the arrow stands on the
## inset edge (the margins above) where the line from the screen's centre to
## the target crosses it, pointing along that line.
static func place(view: Rect2, target: Vector2) -> Dictionary:
	var hidden := {"visible": false, "pos": Vector2.ZERO, "angle": 0.0}
	if not target.is_finite():
		return hidden
	if view.grow(SLACK).has_point(target):
		return hidden
	var centre := view.get_center()
	var direction := target - centre
	if direction.is_zero_approx():
		return hidden
	var inset := Rect2(
		view.position + Vector2(MARGIN_SIDE, MARGIN_TOP),
		view.size - Vector2(MARGIN_SIDE * 2.0, MARGIN_TOP + MARGIN_BOTTOM)
	)
	var t := INF
	if direction.x > 0.0:
		t = minf(t, (inset.end.x - centre.x) / direction.x)
	elif direction.x < 0.0:
		t = minf(t, (inset.position.x - centre.x) / direction.x)
	if direction.y > 0.0:
		t = minf(t, (inset.end.y - centre.y) / direction.y)
	elif direction.y < 0.0:
		t = minf(t, (inset.position.y - centre.y) / direction.y)
	return {"visible": true, "pos": centre + direction * t, "angle": direction.angle()}


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, BOB_PERIOD)
	var next := {"visible": false, "pos": Vector2.ZERO, "angle": 0.0}
	if not hold and target_world.is_finite() and is_inside_tree():
		var viewport := get_viewport()
		var screen := viewport.get_canvas_transform() * target_world
		next = place(viewport.get_visible_rect(), screen)
	var moved: bool = next.visible != _place.visible or not (next.pos as Vector2).is_equal_approx(_place.pos)
	_place = next
	if moved or (_place.visible and not steady):
		queue_redraw()


func _draw() -> void:
	if not _place.visible:
		return
	var bob := 0.0 if steady else sin(_clock / BOB_PERIOD * TAU) * BOB_PX * 0.5
	var forward := Vector2.from_angle(float(_place.angle))
	var side := forward.orthogonal()
	var tip: Vector2 = (_place.pos as Vector2) + forward * bob
	for pass_index in 2:
		var colour := KEYLINE if pass_index == 0 else INK
		var width := STROKE + 2.0 if pass_index == 0 else STROKE
		for chevron in 2:
			var point := tip - forward * GAP * chevron
			var back := point - forward * LENGTH
			draw_polyline(PackedVector2Array([
				(back + side * HALF_WIDTH).round(), point.round(), (back - side * HALF_WIDTH).round(),
			]), colour, width)
