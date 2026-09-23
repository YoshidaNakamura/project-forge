class_name PlayerController
extends CharacterBody2D

signal interaction_requested(target_id: String)
## Fired when the target E would act on changes, including to nothing.
## Main uses it to place the bracket and word the hint - the player itself
## knows where things are but not what they cost.
signal focus_changed(target_id: String)

const StepDust := preload("res://scripts/presentation/step_dust.gd")

@export var speed := 96.0
var controls_enabled := true
var nearby_targets: Array[String] = []
var _focus := ""

## The worker sheet (tools/build_cast_hd.py) is 12x4 frames of 32x48, drawn
## at the painted rooms' density and shown at half scale: rows face S, E, N,
## W; columns 0-1 are the idle breath, 2-3 the same with the eyes shut, 4-11
## an eight-frame stride. A character that slides without stepping is the
## single loudest amateur tell, so the sprite always plays something - a slow
## breath with a blink every few seconds when still, the stride when moving.
const FACING_ROWS := {"S": 0, "E": 1, "N": 2, "W": 3}
const COLUMNS := 12
const WALK_FIRST := 4
const WALK_FRAMES := 8
const WALK_FPS := 18.0
## The idle loop as [column, seconds]: in, out, in, a blink, out.
const IDLE_LOOP := [[0, 1.2], [1, 1.2], [0, 1.0], [2, 0.12], [0, 0.3], [1, 1.2]]
var _facing := "S"
var _anim_clock := 0.0
var _idle_clock := 0.0
var _last_stride := -1


func _ready() -> void:
	$InteractionProbe.area_entered.connect(_on_area_entered)
	$InteractionProbe.area_exited.connect(_on_area_exited)


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		_animate(delta, false)
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	if direction.length_squared() > 0.01:
		_facing = _facing_of(direction)
	_animate(delta, direction.length_squared() > 0.01)


func _facing_of(direction: Vector2) -> String:
	if absf(direction.x) >= absf(direction.y):
		return "E" if direction.x > 0.0 else "W"
	return "S" if direction.y > 0.0 else "N"


func _animate(delta: float, moving: bool) -> void:
	var sprite := $Sprite2D as Sprite2D
	if sprite == null:
		return
	var row: int = FACING_ROWS[_facing]
	if moving:
		_anim_clock += delta * WALK_FPS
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
	if event.is_action_pressed("interact") and not nearby_targets.is_empty():
		interaction_requested.emit(nearby_targets[0])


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
