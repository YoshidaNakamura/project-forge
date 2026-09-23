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

## The worker sheet is 6x4: rows face S, E, N, W; columns are idle 0-1 and
## walk 2-5. A character that slides without stepping is the single loudest
## amateur tell, so the sprite always plays something - a slow idle breath
## when still, a four-frame stride when moving.
const FACING_ROWS := {"S": 0, "E": 1, "N": 2, "W": 3}
const WALK_FPS := 9.0
const IDLE_FPS := 1.6
var _facing := "S"
var _anim_clock := 0.0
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
	_anim_clock += delta * (WALK_FPS if moving else IDLE_FPS)
	var row: int = FACING_ROWS[_facing]
	if moving:
		var stride := int(_anim_clock) % 4
		sprite.frame = row * 6 + 2 + stride
		# A boot lands on frames 0 and 2 of the cycle - two alternating taps.
		if stride != _last_stride and (stride == 0 or stride == 2):
			_step(stride == 0)
		_last_stride = stride
	else:
		sprite.frame = row * 6 + (int(_anim_clock) % 2)
		_last_stride = -1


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
