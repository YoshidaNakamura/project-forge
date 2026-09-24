extends Node2D

## The pulsing bracket every briefing has promised since Chapter 1 shipped.
##
## "A pulsing bracket and the label COMMIT — TIME ADVANCES mark actions that
## move the shift forward" - the player's only explanation of the core
## mechanic, and until now it described nothing. This is the bracket: four
## corners around whatever the player is standing at, coloured by what pressing
## E would actually do.
##
## The corners frame the thing itself (studio review, BUG-01): each anchor
## carries frame_rect, the fitting's bounds in world pixels, and the bracket
## stands MARGIN off it on whole world pixels. An anchor without one gets the
## old square round the anchor. A corner that would cross the player is not
## drawn - a bracket over a face reads as a target on the player.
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
## How far the corners stand off a fitting's frame, in world pixels.
const MARGIN := 2.0
## Two of the art's texels (half a world pixel each): the corners are drawn
## as rects on the rooms' own grid, with a one-texel dark keyline so they
## hold on a lamp-lit floor as well as a dark one.
const THICK := 1.0
const TEXEL := 0.5
const KEYLINE := Color(0.03, 0.04, 0.07, 0.85)
## The player's sprite about their body's origin (player.tscn: 16x24 world
## px, drawn 4 px above the body), for keeping corners off them.
const AVOID_RECT := Rect2(-8, -16, 16, 24)

const COLORS := {
	Mode.COMMIT: Color(0.949, 0.663, 0.231),
	Mode.FREE: Color(0.157, 0.843, 0.816),
	Mode.LOCKED: Color(0.42, 0.49, 0.56),
	Mode.SPENT: Color(0.28, 0.34, 0.40),
}

var mode: int = Mode.FREE
## Who the corners keep off: Main sets the player.
var avoid: Node2D = null
var _pulse := 0.0
## The corners' box about the marker's origin.
var _box := Rect2(-SPAN, -SPAN, SPAN * 2.0, SPAN * 2.0)
## Which corners are left out (bit per corner, _corners() order) - redrawn
## only when that changes, or while the bracket pulses.
var _hidden := 0


## At a world position, or - with a frame - round the fitting it frames:
## the marker's origin at the frame's centre, the corners on frame.grow(MARGIN)
## snapped to whole world pixels.
func show_at(world_position: Vector2, next_mode: int, frame: Rect2 = Rect2()) -> void:
	mode = next_mode
	if frame.has_area():
		var outer := frame.grow(MARGIN)
		var start := outer.position.round()
		var end := outer.end.round()
		var center := (start + end) / 2.0
		global_position = center
		_box = Rect2(start - center, end - start)
	else:
		global_position = world_position
		_box = Rect2(-SPAN, -SPAN, SPAN * 2.0, SPAN * 2.0)
	visible = true
	_hidden = _hidden_corners()
	queue_redraw()


func clear() -> void:
	visible = false


## The corners' box in world space, for tests and the capture tool.
func box() -> Rect2:
	return Rect2(global_position + _box.position, _box.size)


func _process(delta: float) -> void:
	if not visible:
		return
	var hidden := _hidden_corners()
	var changed := hidden != _hidden
	_hidden = hidden
	if mode == Mode.COMMIT:
		# Only the choice that costs something breathes. sin over a tween so the
		# marker owns no resources and works the frame it is created.
		_pulse = fmod(_pulse + delta * 3.4, TAU)
		changed = true
	if changed:
		queue_redraw()


## Each corner as the two rects of its L, the outer edge on the corner point.
func _corners() -> Array:
	var out := []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := Vector2(_box.position.x if sx < 0.0 else _box.end.x,
				_box.position.y if sy < 0.0 else _box.end.y)
			out.append([
				Rect2(corner + Vector2(-ARM if sx > 0.0 else 0.0, -THICK if sy > 0.0 else 0.0), Vector2(ARM, THICK)),
				Rect2(corner + Vector2(-THICK if sx > 0.0 else 0.0, -ARM if sy > 0.0 else 0.0), Vector2(THICK, ARM)),
			])
	return out


## Bit i set: corner i would lie over the player.
func _hidden_corners() -> int:
	if avoid == null or not is_instance_valid(avoid):
		return 0
	# The marker is never rotated or scaled: world offsets are local ones.
	var body := Rect2(avoid.global_position - global_position + AVOID_RECT.position, AVOID_RECT.size).grow(TEXEL)
	var bits := 0
	var corners := _corners()
	for i in corners.size():
		for arm: Rect2 in corners[i]:
			if arm.intersects(body):
				bits |= 1 << i
	# Never nothing: over a small fitting the top two stay (corners 0 and 2).
	if bits == 0b1111:
		bits = 0b1010
	return bits


func _draw() -> void:
	var color: Color = COLORS.get(mode, COLORS[Mode.FREE])
	if mode == Mode.COMMIT:
		color.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse))
	var arms: Array[Rect2] = []
	var corners := _corners()
	for i in corners.size():
		if _hidden & (1 << i):
			continue
		for arm: Rect2 in corners[i]:
			arms.append(arm)
	var keyline := Color(KEYLINE, KEYLINE.a * color.a)
	for arm in arms:
		draw_rect(arm.grow(TEXEL), keyline)
	for arm in arms:
		draw_rect(arm, color)
