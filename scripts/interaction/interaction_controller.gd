class_name InteractionController
extends Node

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

signal confirmation_requested(interaction: Dictionary)
signal free_text_requested(text: String)

var interactions: Dictionary = {}
var pending_id := ""


func configure(authored_interactions: Array) -> void:
	var next: Dictionary = {}
	for interaction in authored_interactions:
		if typeof(interaction) != TYPE_DICTIONARY:
			continue
		var copied: Dictionary = interaction.duplicate(true)
		if typeof(copied.get("id")) != TYPE_STRING:
			continue
		next[copied["id"]] = copied
	interactions = next
	pending_id = ""


func request_target(target_id: String, world_flags: Dictionary) -> bool:
	for interaction in interactions.values():
		if String(interaction.get("target", "")) != target_id:
			continue
		if not _conditions_met(interaction, world_flags):
			continue
		# Refuse replacing an in-flight advancing confirm; caller must cancel first.
		if interaction.get("advances_time", false) and not pending_id.is_empty():
			return false
		_request(interaction)
		return true
	return false


func confirm():
	if pending_id.is_empty() or not interactions.has(pending_id):
		pending_id = ""
		return null
	var result = InteractionResult.from_content(interactions[pending_id])
	pending_id = ""
	return result


func cancel() -> void:
	pending_id = ""


func _request(interaction: Dictionary) -> void:
	if interaction.get("advances_time", false):
		pending_id = String(interaction["id"])
		# Emit a deep copy so listeners cannot mutate stored authored content.
		confirmation_requested.emit(interaction.duplicate(true))
	else:
		# Free-text cancels any pending confirmation so confirm() cannot commit stale state.
		pending_id = ""
		free_text_requested.emit(String(interaction.get("text", "")))


func _conditions_met(interaction: Dictionary, world_flags: Dictionary) -> bool:
	for flag in interaction.get("requires", []):
		if not world_flags.has(flag):
			return false
	for flag in interaction.get("forbids", []):
		if world_flags.has(flag):
			return false
	return true
