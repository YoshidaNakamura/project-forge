class_name PlayerController
extends CharacterBody2D

signal interaction_requested(target_id: String)
## Fired when the target E would act on changes, including to nothing.
## Main uses it to place the bracket and word the hint - the player itself
## knows where things are but not what they cost.
signal focus_changed(target_id: String)
## E pressed with nothing in reach (build 69): Main answers it, so a press is
## never met with silence.
signal interaction_missed

const StepDust := preload("res://scripts/presentation/step_dust.gd")
const MilestonePing := preload("res://scripts/app/milestone_ping.gd")

@export var speed := 96.0
var controls_enabled := true:
	set(value):
		if value and not controls_enabled:
			_controls_back_msec = Time.get_ticks_msec()
		controls_enabled = value
## E is ignored for this long after the controls come back (R3-02): the press
## that closed a line must not be the press that opens the next thing - on a
## pad, A is both. Actions sent by code (the tests, the certs) are not keys.
const INTERACT_GUARD_MS := 250
var _controls_back_msec := -100000
var nearby_targets: Array[String] = []
## Targets that are people (Main fills it from the room's cast): E at a
## person turns the worker to them to talk - hands stay down; a reach is for
## things.
var people: Array[String] = []
var _focus := ""

## The worker sheet (tools/build_cast_hd.py) is 14x4 frames of 32x48, drawn
## at the painted rooms' density and shown at half scale: rows face S, E, N,
## W; columns 0-1 are the idle breath, 2-3 the same with the eyes shut, 4-11
## an eight-frame stride, 12-13 a reach. A character that slides without
## stepping is the single loudest amateur tell, so the sprite always plays
## something - a slow breath with a blink every few seconds when still, the
## stride when moving - and pressing E at something turns the worker to it
## and puts their hands to it for as long as what it opened stays open.
## The stride follows the motion, not the keys (R3-05): pushed into a
## console, a wall or a person the body covers nothing, so it stands - the
## full stride with its footsteps and dust over a body going nowhere was the
## other loud tell, and the commit targets are solid, so it showed at
## nearly every interaction. Sliding along a wall, the stride slows to the
## share of speed really covered.
const FACING_ROWS := {"S": 0, "E": 1, "N": 2, "W": 3}
const COLUMNS := 14
const WALK_FIRST := 4
const WALK_FRAMES := 8
## The walk's cadence (studio review, CAST-03: A/B 18 against 14 at the
## follow zoom, speed held at 96). The side stride carries the planted foot
## back about 7 world px a step while the body covers 21 at 18 fps and 27 at
## 14: 18 skates least, and reads as walking, not marching. Speed never
## changes with it (the walk audit's reach depends on speed alone).
const WALK_FPS := 18.0
## Below this share of speed really covered the body is standing, whatever
## the keys say.
const WALK_FLOOR := 0.2
const REACH_FIRST := 12
const REACH_FPS := 2.5
## A reach lasts at least this long, even when E opened nothing that holds.
const REACH_MIN := 0.5
const TOUCH_REACH := 2.0
## Left standing with nothing open, the worker glances aside now and then.
const GLANCE_AFTER := 9.0
const GLANCE_HOLD := 1.4
## The idle loop as [column, seconds]: in, out, in, a blink, out.
const IDLE_LOOP := [[0, 1.2], [1, 1.2], [0, 1.0], [2, 0.12], [0, 0.3], [1, 1.2]]
var _facing := "S"
## The sprite's place under the body (player.tscn), kept when it is snapped.
const SPRITE_OFFSET := Vector2(0, -4)
## The figure, looked up once (it was found again on every tick). Null on a
## bare controller with no sprite, which then animates nothing (R4-37).
@onready var _sprite := get_node_or_null("Sprite2D") as Sprite2D
var _anim_clock := 0.0
var _idle_clock := 0.0
var _last_stride := -1
## Seconds into a reach; below zero when not reaching.
var _reach := -1.0
var _still := 0.0
var _glance_left := 0.0
var _home_facing := "S"
## Once the body has really walked. note() already sends at most once per page load.
var _noted_first_move := false


func _ready() -> void:
	$InteractionProbe.area_entered.connect(_on_area_entered)
	$InteractionProbe.area_exited.connect(_on_area_exited)


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		_animate(delta, false)
		_snap_sprite()
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	_stride(delta, direction, _real_speed())


## How fast the body really went this tick, after the walls had their say.
## Outside a running physics world (the test harness) the engine reports
## nothing finite; that is standing still, not a poisoned clock.
func _real_speed() -> float:
	var moved := get_real_velocity().length()
	return moved if is_finite(moved) else 0.0


## The keys turn the worker and end a reach; the motion drives the stride.
## `moved` is the speed really covered: under WALK_FLOOR of `speed` the body
## stands, above it the stride runs at that share of its cadence, so the
## feet keep time with the floor going by. Steps and dust follow the stride,
## as before.
func _stride(delta: float, direction: Vector2, moved: float) -> void:
	if direction.length_squared() > 0.01:
		_facing = _facing_of(direction)
		_reach = -1.0
	var walking := speed > 0.0 and moved > speed * WALK_FLOOR
	if walking and not _noted_first_move:
		_noted_first_move = true
		MilestonePing.note(MilestonePing.FIRST_MOVE)
	_animate(delta, walking, clampf(moved / speed, 0.0, 1.0) if walking else 0.0)
	_snap_sprite()


## The press was refused (R3-05): the hands come down at once, the facing
## stays on the thing that said no.
func cancel_reach() -> void:
	_reach = -1.0
	_idle_clock = 0.0


## The body moves in floats (physics, the walk audit and the camera's ease
## read it); what is drawn stands on half a world pixel - one texel of the
## sprite - so the figure never smears between screen pixels mid-stride.
func _snap_sprite() -> void:
	var sprite := get_node_or_null("Sprite2D") as Node2D
	if sprite == null:
		return
	sprite.global_position = (global_position * 2.0).round() / 2.0 + SPRITE_OFFSET


func _facing_of(direction: Vector2) -> String:
	if absf(direction.x) >= absf(direction.y):
		return "E" if direction.x > 0.0 else "W"
	return "S" if direction.y > 0.0 else "N"


## True when the body is flush against solid geometry in the direction it
## faces; Main uses this to say "nothing to use here" instead of "walk closer".
func touching_solid() -> bool:
	if not is_inside_tree():
		return false
	var dir := Vector2.ZERO
	match _facing:
		"N":
			dir = Vector2(0.0, -1.0)
		"S":
			dir = Vector2(0.0, 1.0)
		"E":
			dir = Vector2(1.0, 0.0)
		"W":
			dir = Vector2(-1.0, 0.0)
	return test_move(global_transform, dir * TOUCH_REACH)


## `pace` is the stride's share of its full cadence: 1 at full speed, less
## when the body is held back by a wall it slides along.
func _animate(delta: float, moving: bool, pace: float = 1.0) -> void:
	if _sprite == null:
		_sprite = get_node_or_null("Sprite2D") as Sprite2D
	var sprite := _sprite
	if sprite == null:
		return
	_glance(delta, moving)
	var row: int = FACING_ROWS[_facing]
	if _reach >= 0.0 and not moving:
		_reach += delta
		if controls_enabled and _reach >= REACH_MIN:
			_reach = -1.0
			_idle_clock = 0.0
		else:
			sprite.frame = row * COLUMNS + REACH_FIRST + (int(_reach * REACH_FPS) % 2)
			_last_stride = -1
			return
	if moving:
		_anim_clock += delta * WALK_FPS * pace
		var stride := int(_anim_clock) % WALK_FRAMES
		sprite.frame = row * COLUMNS + WALK_FIRST + stride
		# A boot lands on frames 0 and 4 of the stride - two alternating taps.
		if stride != _last_stride and (stride == 0 or stride == 4):
			_step(stride == 0)
		_last_stride = stride
		_idle_clock = 0.0
	else:
		_idle_clock += delta
		sprite.frame = row * COLUMNS + idle_column(_idle_clock)
		_last_stride = -1


## Standing still with the controls free for GLANCE_AFTER, the worker looks
## off to one side for GLANCE_HOLD and back. Moving, reaching or a panel
## being open resets the wait; moving mid-glance keeps the new heading.
func _glance(delta: float, moving: bool) -> void:
	if moving or _reach >= 0.0 or not controls_enabled:
		if _glance_left > 0.0 and not moving:
			_facing = _home_facing
		_glance_left = 0.0
		_still = 0.0
		return
	if _glance_left > 0.0:
		_glance_left -= delta
		if _glance_left <= 0.0:
			_facing = _home_facing
		return
	_still += delta
	if _still >= GLANCE_AFTER:
		_still = 0.0
		_home_facing = _facing
		_facing = ("E" if randf() < 0.5 else "W") if _facing in ["S", "N"] else "S"
		_glance_left = GLANCE_HOLD


## Which idle column shows `seconds` into standing still.
static func idle_column(seconds: float) -> int:
	var total := 0.0
	for step in IDLE_LOOP:
		total += float(step[1])
	var at := fmod(seconds, total)
	for step in IDLE_LOOP:
		at -= float(step[1])
		if at < 0.0:
			return int(step[0])
	return int(IDLE_LOOP[0][0])


func _step(left_foot: bool) -> void:
	_scuff(left_foot)
	var player := get_node_or_null("StepPlayer") as AudioStreamPlayer
	if player == null:
		return
	var path := "res://assets/audio/footstep_a.wav" if left_foot else "res://assets/audio/footstep_b.wav"
	if not ResourceLoader.exists(path):
		return
	player.stream = load(path)
	player.pitch_scale = randf_range(0.94, 1.06)
	player.play()


## Dust where the boot landed - left in the room, not carried along.
func _scuff(left_foot: bool) -> void:
	var room := get_parent() as Node2D
	if room == null or not is_inside_tree():
		return
	var dust := StepDust.new()
	dust.position = room.to_local(global_position + Vector2(-2.0 if left_foot else 2.0, 8.0)).round()
	room.add_child(dust)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event.is_action_pressed("interact"):
		if not event is InputEventAction \
				and Time.get_ticks_msec() - _controls_back_msec < INTERACT_GUARD_MS:
			return
		if nearby_targets.is_empty():
			interaction_missed.emit()
			return
		_face_target(nearby_targets[0])
		_reach = -1.0 if nearby_targets[0] in people else 0.0
		interaction_requested.emit(nearby_targets[0])


## Whether the worker is reaching for something right now.
func is_reaching() -> bool:
	return _reach >= 0.0


## Turn to what E is about to act on, so the hands go to it.
func _face_target(target_id: String) -> void:
	var probe := get_node_or_null("InteractionProbe") as Area2D
	if probe == null:
		return
	for area in probe.get_overlapping_areas():
		if String(area.get_meta("target_id", "")) == target_id:
			var to := area.global_position - global_position
			if to.length_squared() > 1.0:
				_facing = _facing_of(to)
			return


func _on_area_entered(area: Area2D) -> void:
	var target_id := String(area.get_meta("target_id", ""))
	if not target_id.is_empty() and target_id not in nearby_targets:
		nearby_targets.append(target_id)
	_sync_focus()


func _on_area_exited(area: Area2D) -> void:
	nearby_targets.erase(String(area.get_meta("target_id", "")))
	_sync_focus()


func _sync_focus() -> void:
	var next := "" if nearby_targets.is_empty() else nearby_targets[0]
	if next == _focus:
		return
	_focus = next
	focus_changed.emit(next)
