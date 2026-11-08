extends Camera2D

## Frames the player the way pixel-art games do: close, and following.
##
## Every room used to sit whole on screen - forty tiles across, a person
## twenty-four pixels tall at 720p. That is how a prototype looks: a diorama
## seen from across the room. Pixel-art games frame the character at four
## screen pixels to the art pixel and let the room unfold as they walk. The
## camera follows with a short ease, never shows past the room's edge, and
## lifts the frame while a conversation holds the bottom of the screen - as
## far as the speakers need to stand above the panel, and no further.

## Zoom on the 640x360 world: 2 puts a quarter of the room in view at four
## screen pixels per art pixel (1280x720). Whole numbers keep pixels square.
@export var follow_zoom := 2.0
## How fast the frame catches the player; higher is tighter.
@export var ease_speed := 7.0

## The canvas (640x360) rows the dialogue box covers while a line is up:
## Main sets box_rows from the panel's real top edge (dialogue_panel.box_top,
## taller at a larger text size); BOX_ROWS is the 100% box with its name
## tab. Converted to world units at the current zoom.
const CANVAS_ROWS := 360.0
const BOX_ROWS := 114.0
## A line lifts the frame only as far as its subjects need to stand
## LIFT_CLEAR world px above the box's top edge, never past LIFT_MAX
## (studio review round 3, R3-08): every line used to lift the whole frame
## 26 world px - some 50 canvas px - a wall fitting already above the box
## included.
const LIFT_MAX := 26.0
const LIFT_CLEAR := 6.0
## The player's sprite about the body's origin (player.tscn: 16x24 world
## px, drawn 4 px above the body) - the subject every line has.
const PLAYER_RECT := Rect2(-8, -16, 16, 24)
## Seconds the establishing shot takes to settle from the whole room onto
## the player.
const ESTABLISH_EASE := 2.2
## The camera rests on half a world pixel (studio review, TECH-01): at the
## follow zoom that is one texel of the cast and half a texel of the room,
## so both grids land on whole screen pixels and nothing shimmers while the
## frame eases. The zoom only ever sits at 1 or 2 - a punch kicks the frame
## by this much for PUNCH_FRAMES frames instead of pushing the zoom.
const SNAP := 2.0
const PUNCH_KICK := 0.5
const PUNCH_FRAMES := 2
## How far ahead of a walking player the frame leads, in world pixels: a
## little more of where they are going, a little less of where they were.
const LEAD := 18.0

var target: Node2D
var room_size := Vector2(640, 360)
## Set by Main while the dialogue panel is up.
var dialogue_open := false:
	set(value):
		dialogue_open = value
		_apply_limits()
## What the line is about besides the player, as world rects (Main,
## frame_line): the speaker's sprite, or the fitting worked on.
var subjects: Array = []
var box_rows := BOX_ROWS
## 0 = the whole room in view, 1 = close on the player. Only an establishing
## shot moves it.
var _establish := 1.0
var _establish_tween: Tween
var _lead := Vector2.ZERO
## Where the frame is easing toward the player, before it snaps.
var _pos := Vector2.ZERO
var _kick := Vector2.ZERO
var _kick_frames := 0
## A jolt Main tweens on an impact (commit, alarm), in world pixels; it is
## snapped with the frame, so the shake moves in whole texels.
var jolt := Vector2.ZERO
## The steady camera (a setting): no establishing zoom, no punch, no lead,
## no closing withdrawal, no glance - it only follows.
var steady := false
## Seconds a glance takes to ease onto its point, and back.
const GLANCE_EASE := 0.6
## A glance (Main, a fresh run's first shift): the frame eases from the
## player to a world point, holds, and eases back (teardown 85, fault 4: the
## first step sat off screen and strangers wandered for minutes). 0 = on the
## player, 1 = on the point.
var _glance := 0.0
var _glance_at := Vector2.ZERO
var _glance_hold := 0.0
## Seconds into the glance; below 0 when none is under way. Stepped by
## _process, not a Tween, so the harness can step it too.
var _glance_time := -1.0


func _ready() -> void:
	var room := get_parent()
	var backdrop := room.get_node_or_null("Backdrop") as Sprite2D
	if backdrop != null and backdrop.texture != null:
		room_size = backdrop.texture.get_size() * backdrop.scale
	# The ease is ours, so the frame can be snapped after it.
	position_smoothing_enabled = false
	_apply_limits()
	target = room.get_node_or_null("Player") as Node2D
	snap_to_target()


func _process(delta: float) -> void:
	_step_glance(delta)
	if _kick_frames > 0:
		_kick_frames -= 1
		if _kick_frames == 0:
			_kick = Vector2.ZERO
	if target != null and is_instance_valid(target):
		var moving: Vector2 = target.get("velocity") if "velocity" in target else Vector2.ZERO
		var want := moving.normalized() * LEAD if moving.length() > 1.0 and not steady else Vector2.ZERO
		_lead = _lead.lerp(want, 1.0 - exp(-delta * 2.5))
		_pos = _pos.lerp(_aim(), 1.0 - exp(-delta * ease_speed))
		_frame()


## Open on the whole room, then settle on the player - the establishing shot
## film gives a new place, and the one look at the room's layout the close
## camera otherwise never offers. `hold` is how long the wide view stays.
func establish(hold: float) -> void:
	if steady:
		snap_to_target()
		return
	if _establish_tween != null:
		_establish_tween.kill()
	_establish = 0.0
	_frame()
	reset_smoothing()
	_establish_tween = create_tween()
	_establish_tween.tween_interval(hold)
	var settle := _establish_tween.tween_property(self, "_establish", 1.0, ESTABLISH_EASE)
	settle.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The closing shot: the frame lets go of the player and draws back to the
## whole room, slowly - the establishing shot run in reverse, for the end of
## the shift.
func withdraw(duration: float) -> void:
	if steady:
		return
	if _establish_tween != null:
		_establish_tween.kill()
	_establish_tween = create_tween()
	var leave := _establish_tween.tween_property(self, "_establish", 0.0, duration)
	leave.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A kick of half a world pixel toward what the player worked on, for two
## frames: the shift just moved forward. Decorative.
func punch(toward: Vector2 = Vector2.UP) -> void:
	if steady:
		return
	var axis := Vector2(signf(toward.x), 0.0) if absf(toward.x) > absf(toward.y) else Vector2(0.0, signf(toward.y))
	if axis == Vector2.ZERO:
		axis = Vector2.UP
	_kick = axis * PUNCH_KICK
	_kick_frames = PUNCH_FRAMES
	_frame()


## Look at `at` (a world point) for `hold` seconds, then come back to the
## player. Nothing for the steady camera.
func glance(at: Vector2, hold: float) -> void:
	if steady:
		return
	_glance_at = at
	_glance_hold = maxf(0.0, hold)
	_glance = 0.0
	_glance_time = 0.0


func is_glancing() -> bool:
	return _glance_time >= 0.0


## Moves a glance on by `delta` seconds: a sine ease onto the point, the
## hold, a sine ease back. It waits while an establishing shot holds the
## whole room - the frame is wide then, so a glance run under it would be
## seen by nobody (build 66 review: a fast reader is through the briefing
## inside the 4 s wide shot).
func _step_glance(delta: float) -> void:
	if _glance_time < 0.0:
		return
	if _establish < 1.0:
		return
	_glance_time += delta
	var t := _glance_time
	if t >= GLANCE_EASE * 2.0 + _glance_hold:
		_glance_time = -1.0
		_glance = 0.0
	elif t < GLANCE_EASE:
		_glance = 0.5 - 0.5 * cos(PI * t / GLANCE_EASE)
	elif t < GLANCE_EASE + _glance_hold:
		_glance = 1.0
	else:
		_glance = 0.5 + 0.5 * cos(PI * (t - GLANCE_EASE - _glance_hold) / GLANCE_EASE)


## Jump straight to the player - after a load or a teleport the frame should
## already be there, not glide across the room to find them. Cuts any
## establishing shot, and any glance, short.
func snap_to_target() -> void:
	if _establish_tween != null:
		_establish_tween.kill()
	_glance_time = -1.0
	_glance = 0.0
	_establish = 1.0
	_lead = Vector2.ZERO
	if target != null and is_instance_valid(target):
		_pos = _aim()
		_frame()
	reset_smoothing()


func _frame() -> void:
	var z := lerpf(1.0, follow_zoom, _establish)
	zoom = Vector2(z, z)
	HeroLod.set_zoom(z)
	var at := (room_size / 2.0).lerp(_pos, _establish) + jolt + _kick
	if _establish <= 0.0 or _establish >= 1.0:
		at = (at * SNAP).round() / SNAP
	global_position = at
	if dialogue_open:
		_apply_limits()


## A line is up: what it is about (world rects; the player is always one)
## and the canvas rows its box covers. Main calls it before dialogue_open.
func frame_line(rects: Array, rows: float) -> void:
	subjects = rects.duplicate()
	box_rows = rows
	_apply_limits()


## How far the frame lifts for the line on screen, in world pixels: only
## as far as the lowest subject needs to stand LIFT_CLEAR above the box's
## top edge, never past LIFT_MAX, on half world pixels - 0 for a wall
## fitting the player already stands under. The box's top edge in the world
## is the view's bottom (the room's floor at the lowest) less the box's
## rows at the current zoom.
func lift() -> float:
	if not dialogue_open or target == null or not is_instance_valid(target):
		return 0.0
	var z := maxf(zoom.y, 0.01)
	var half := CANVAS_ROWS / z / 2.0
	var aim_y := target.global_position.y + _lead.y
	var view_bottom := minf(aim_y + half, room_size.y)
	var box_top := view_bottom - box_rows / z
	var bottom := target.global_position.y + PLAYER_RECT.end.y
	for rect in subjects:
		bottom = maxf(bottom, (rect as Rect2).end.y)
	var needed := clampf(bottom + LIFT_CLEAR - box_top, 0.0, LIFT_MAX)
	return ceilf(needed * SNAP) / SNAP


func _aim() -> Vector2:
	var on_player := target.global_position + Vector2(0, lift()) + _lead
	if _glance <= 0.0:
		return on_player
	return on_player.lerp(_glance_at, _glance)


func _apply_limits() -> void:
	limit_left = 0
	limit_top = 0
	limit_right = int(room_size.x)
	# Under the box the view may run past the floor by the lift alone: the
	# box covers it.
	limit_bottom = int(ceilf(room_size.y + lift()))
