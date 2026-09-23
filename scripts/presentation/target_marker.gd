extends Node2D

## The pulsing bracket every briefing has promised since Chapter 1 shipped.
##
## "A pulsing bracket and the label COMMIT — TIME ADVANCES mark actions that
## move the shift forward" - the player's only explanation of the core
## mechanic, and until now it described nothing. This is the bracket: four
## corners around whatever the player is standing at, coloured by what pressing
## E would actually do.
##
## It lives in the room's world space and dies with the room, so a new chapter
## can never inherit a marker pointing at a door that no longer exists.

## What E means here. COMMIT pulses amber because it spends the shift; FREE
## holds steady cyan because reading costs nothing; LOCKED and SPENT are the
## ship's grey - present, so the player knows the object is real, and quiet,
## so it does not beg.
enum Mode { COMMIT, FREE, LOCKED, SPENT }

const SPAN := 13.0
const ARM := 5.0
## Two of the art's texels (half a world pixel each): the corners are drawn
## as rects on the rooms' own grid, with a one-texel dark keyline so they
## hold on a lamp-lit floor as well as a dark one.
const THICK := 1.0
const TEXEL := 0.5
const KEYLINE := Color(0.03, 0.04, 0.07, 0.85)

const COLORS := {
	Mode.COMMIT: Color(0.949, 0.663, 0.231),
	Mode.FREE: Color(0.157, 0.843, 0.816),
	Mode.LOCKED: Color(0.42, 0.49, 0.56),
	Mode.SPENT: Color(0.28, 0.34, 0.40),
}

var mode: int = Mode.FREE
var _pulse := 0.0


func show_at(world_position: Vector2, next_mode: int) -> void:
	global_position = world_position
	mode = next_mode
	visible = true
	queue_redraw()


func clear() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible or mode != Mode.COMMIT:
		return
	# Only the choice that costs something breathes. sin over a tween so the
	# marker owns no resources and works the frame it is created.
	_pulse = fmod(_pulse + delta * 3.4, TAU)
	queue_redraw()


func _draw() -> void:
	var color: Color = COLORS.get(mode, COLORS[Mode.FREE])
	if mode == Mode.COMMIT:
		color.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse))
	var arms: Array[Rect2] = []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			# Each corner is an L whose outer edge sits on the corner point.
			var corner := Vector2(SPAN * sx, SPAN * sy)
			arms.append(Rect2(corner + Vector2(-ARM if sx > 0.0 else 0.0, -THICK if sy > 0.0 else 0.0),
				Vector2(ARM, THICK)))
			arms.append(Rect2(corner + Vector2(-THICK if sx > 0.0 else 0.0, -ARM if sy > 0.0 else 0.0),
				Vector2(THICK, ARM)))
	var keyline := Color(KEYLINE, KEYLINE.a * color.a)
	for arm in arms:
		draw_rect(arm.grow(TEXEL), keyline)
	for arm in arms:
		draw_rect(arm, color)
