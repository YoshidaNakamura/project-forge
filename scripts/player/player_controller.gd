class_name PlayerController
extends CharacterBody2D

signal interaction_requested(target_id: String)
## Fired when the target E would act on changes, including to nothing.
## Main uses it to place the bracket and word the hint - the player itself
## knows where things are but not what they cost.
signal focus_changed(target_id: String)

@export var speed := 96.0
var controls_enabled := true
var nearby_targets: Array[String] = []
var _focus := ""


func _ready() -> void:
	$InteractionProbe.area_entered.connect(_on_area_entered)
	$InteractionProbe.area_exited.connect(_on_area_exited)


func _physics_process(_delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()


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
