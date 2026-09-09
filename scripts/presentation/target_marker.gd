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
const THICK := 1.6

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
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := Vector2(SPAN * sx, SPAN * sy)
			draw_line(corner, corner + Vector2(-ARM * sx, 0), color, THICK)
			draw_line(corner, corner + Vector2(0, -ARM * sy), color, THICK)
