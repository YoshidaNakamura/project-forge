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

## What E means here. COMMIT pulses the cost's amber because it spends the
## shift; FREE holds the free cyan because reading costs nothing; LOCKED and
## SPENT are the interface's own steps down - present, so the player knows
## the object is real, and quiet, so it does not beg. The tokens are
## UiPalette's (R3-05), so the bracket, the glint and the prompt under it
## agree on what a colour means.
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
	Mode.COMMIT: UiPalette.COST,
	Mode.FREE: UiPalette.FREE,
	Mode.LOCKED: UiPalette.DIM,
	Mode.SPENT: UiPalette.FAINT,
}
## A new target is acquired (R3-05): the corners start this many world
## pixels out and step in one a frame - the bracket closes on the thing.
const ACQUIRE_PX := 2
## A refused press (R3-05): the corners knock SHAKE_PX one way and the other
## SHAKE_COUNT times, SHAKE_STEP apart, then the flash fades to the mode's
## own colour over REFUSE_FADE. The flash is body ink, not an alarm: a door
## that will not open yet is not an emergency.
const SHAKE_PX := 1.0
const SHAKE_COUNT := 4
const SHAKE_STEP := 0.045
const REFUSE_FADE := 0.3
const REFUSE_END := SHAKE_COUNT * SHAKE_STEP + REFUSE_FADE
const REFUSE_FLASH := UiPalette.INK

var mode: int = Mode.FREE
## Who the corners keep off: Main sets the player.
var avoid: Node2D = null
## The steady camera (settings, through Main): the corners never move on
## their own - no acquire step, no knock - only the colour answers.
var steady := false
## When the last press here was refused (ticks, ms); long ago for never.
var refused_msec := -100000
var _pulse := 0.0
## The corners' box about the marker's origin.
var _box := Rect2(-SPAN, -SPAN, SPAN * 2.0, SPAN * 2.0)
## Which corners are left out (bit per corner, _corners() order) - redrawn
## only when that changes, or while the bracket pulses.
var _hidden := 0
## The corner rects and the corner bits, with the box, the stand-off and the
## player's place they were built from: none of those change while the bracket
## and the player hold still, so neither is rebuilt every frame.
var _corners_cache: Array = []
var _corners_box := Rect2()
var _corners_take := -1
var _hidden_at := Vector2.INF
var _hidden_body := Vector2.INF
var _hidden_box := Rect2()
var _hidden_take := -1
var _hidden_bits := -1
## World pixels the corners still stand out from their place, closing in.
var _acquire := 0
## Set by show_at, cleared by the first _process after it: the acquire is
## shown a frame at its full stand-off before it starts closing (show_at
## comes from the physics step or an input, which run before _process in
## the same frame, so a decrement there would skip the first step).
var _acquire_fresh := false
## Seconds into a refusal; INF when none is playing.
var _refuse_t := INF


## At a world position, or - with a frame - round the fitting it frames:
## the marker's origin at the frame's centre, the corners on frame.grow(MARGIN)
## snapped to whole world pixels.
func show_at(world_position: Vector2, next_mode: int, frame: Rect2 = Rect2()) -> void:
	var was_visible := visible
	var was_at := global_position
	var was_box := _box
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
	# A target newly taken - or come back to - is acquired, and a refusal
	# still playing on the last one ends with it. A refresh of the same
	# target (its state changed under the bracket) keeps both as they are.
	if not was_visible or was_at != global_position or was_box != _box:
		_acquire = 0 if steady else ACQUIRE_PX
		_acquire_fresh = _acquire > 0
		_refuse_t = INF
	_hidden = _hidden_corners()
	queue_redraw()


func clear() -> void:
	visible = false


## The answer to E at a target that takes nothing now: the knock and the
## fade (steady: the fade alone). Main calls it when the request is refused;
## the time is kept so a test can see the refusal happened.
func refuse() -> void:
	refused_msec = Time.get_ticks_msec()
	_refuse_t = 0.0
	queue_redraw()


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
	if _acquire_fresh:
		_acquire_fresh = false
	elif _acquire > 0:
		_acquire -= 1
		changed = true
	if _refuse_t < REFUSE_END:
		_refuse_t += delta
		changed = true
	if changed:
		queue_redraw()


## Each corner as the two rects of its L, the outer edge on the corner point
## - pushed _acquire world pixels out while the bracket is still closing in.
## The rects are kept: they only move with the box or the stand-off.
func _corners() -> Array:
	if _corners_cache.is_empty() or _corners_box != _box or _corners_take != _acquire:
		_corners_box = _box
		_corners_take = _acquire
		_corners_cache = _build_corners()
	return _corners_cache


func _build_corners() -> Array:
	var out := []
	var out_by := float(_acquire)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := Vector2(_box.position.x - out_by if sx < 0.0 else _box.end.x + out_by,
				_box.position.y - out_by if sy < 0.0 else _box.end.y + out_by)
			out.append([
				Rect2(corner + Vector2(-ARM if sx > 0.0 else 0.0, -THICK if sy > 0.0 else 0.0), Vector2(ARM, THICK)),
				Rect2(corner + Vector2(-THICK if sx > 0.0 else 0.0, -ARM if sy > 0.0 else 0.0), Vector2(THICK, ARM)),
			])
	return out


## Bit i set: corner i would lie over the player.
func _hidden_corners() -> int:
	if avoid == null or not is_instance_valid(avoid):
		return 0
	# The marker is never rotated or scaled: world offsets are local ones. The
	# bits are kept too: a still player at a still bracket hides the same ones.
	if _hidden_bits >= 0 and _hidden_at == global_position and _hidden_body == avoid.global_position \
			and _hidden_box == _box and _hidden_take == _acquire:
		return _hidden_bits
	_hidden_at = global_position
	_hidden_body = avoid.global_position
	_hidden_box = _box
	_hidden_take = _acquire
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
	_hidden_bits = bits
	return bits


## The corners' colour this frame: the mode's own, or - just refused - the
## flash, fading back to it once the knocks are done.
func _colour() -> Color:
	var own: Color = COLORS.get(mode, COLORS[Mode.FREE])
	if _refuse_t >= REFUSE_END:
		return own
	var k := clampf((_refuse_t - SHAKE_COUNT * SHAKE_STEP) / REFUSE_FADE, 0.0, 1.0)
	return REFUSE_FLASH.lerp(own, k)


## Where the refusal has the corners this frame: SHAKE_PX one way, then the
## other, whole world pixels; nowhere once the knocks are done, and never on
## the steady camera.
func _knock() -> Vector2:
	if steady or _refuse_t >= SHAKE_COUNT * SHAKE_STEP:
		return Vector2.ZERO
	return Vector2(SHAKE_PX if int(_refuse_t / SHAKE_STEP) % 2 == 0 else -SHAKE_PX, 0.0)


func _draw() -> void:
	var color := _colour()
	if mode == Mode.COMMIT:
		color.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse))
	var knock := _knock()
	var arms: Array[Rect2] = []
	var corners := _corners()
	for i in corners.size():
		if _hidden & (1 << i):
			continue
		for arm: Rect2 in corners[i]:
			arms.append(Rect2(arm.position + knock, arm.size))
	var keyline := Color(KEYLINE, KEYLINE.a * color.a)
	for arm in arms:
		draw_rect(arm.grow(TEXEL), keyline)
	for arm in arms:
		draw_rect(arm, color)
