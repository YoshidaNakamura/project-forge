class_name ChapterState
extends RefCounted

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

var action_count := 0
var flags: Dictionary = {}
var completed_duties: Array[String] = []
var applied_interactions: Array[String] = []
var triggered_thresholds: Array[String] = []
var thresholds: Array[Dictionary] = []


func configure(authored_thresholds: Array) -> void:
	thresholds.assign(authored_thresholds.duplicate(true))


func apply_interaction(result: InteractionResult) -> Dictionary:
	if result.interaction_id in applied_interactions:
		return _event(result, "interaction already applied", "")

	for flag_id in result.set_flags:
		flags[flag_id] = true
	for duty_id in result.complete_duties:
		if duty_id not in completed_duties:
			completed_duties.append(duty_id)
	applied_interactions.append(result.interaction_id)

	var threshold_id := ""
	if result.advances_time:
		action_count += 1
		for threshold in thresholds:
			if (
				int(threshold["at_action"]) == action_count
				and String(threshold["id"]) not in triggered_thresholds
			):
				threshold_id = threshold["id"]
				triggered_thresholds.append(threshold_id)
				var threshold_flags: Array[String] = []
				threshold_flags.assign(threshold["set_flags"])
				for flag_id in threshold_flags:
					flags[flag_id] = true
				break

	return _event(result, "", threshold_id)


func snapshot() -> Dictionary:
	return {
		"action_count": action_count,
		"flags": flags.duplicate(true),
		"completed_duties": completed_duties.duplicate(),
		"applied_interactions": applied_interactions.duplicate(),
		"triggered_thresholds": triggered_thresholds.duplicate(),
	}


func restore(data: Dictionary) -> void:
	action_count = int(data["action_count"])
	flags = data["flags"].duplicate(true)
	completed_duties.assign(data["completed_duties"].duplicate(true))
	applied_interactions.assign(data["applied_interactions"].duplicate(true))
	triggered_thresholds.assign(data["triggered_thresholds"].duplicate(true))


func _event(result: InteractionResult, error: String, threshold_id: String) -> Dictionary:
	return {
		"error": error,
		"interaction_id": result.interaction_id,
		"action_count": action_count,
		"set_flags": result.set_flags.duplicate(),
		"complete_duties": result.complete_duties.duplicate(),
		"grant_clues": result.grant_clues.duplicate(),
		"text": result.text,
		"threshold_id": threshold_id,
	}
