class_name ChapterState
extends RefCounted

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

var action_count := 0
var flags: Dictionary = {}
var completed_duties: Array[String] = []
var applied_interactions: Array[String] = []
var triggered_thresholds: Array[String] = []
var thresholds: Array[Dictionary] = []
var action_budget := 6


func configure(authored_thresholds: Array, budget: int = 6) -> void:
	# Reconfiguring means a new chapter, so runtime state resets - the evidence,
	# board and report models already behave this way. Without it a second
	# chapter would inherit the first chapter's action count and flags.
	thresholds.assign(authored_thresholds.duplicate(true))
	if budget > 0:
		action_budget = budget
	action_count = 0
	flags = {}
	completed_duties = []
	applied_interactions = []
	triggered_thresholds = []


## The report is the exit; the budget is only the pressure. Completion used to
## also require action_count == action_budget, which was harmless while the one
## legal order spent exactly the budget - but the moment a chapter offers more
## actions than it allows, a frugal player who filed early would stand in a
## finished shift the game refused to end.
func is_prototype_complete() -> bool:
	return flags.has("report_submitted")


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
	for key in [
		"action_count",
		"flags",
		"completed_duties",
		"applied_interactions",
		"triggered_thresholds",
	]:
		if not data.has(key):
			return

	var restored_action_count: int
	match typeof(data["action_count"]):
		TYPE_INT:
			if data["action_count"] < 0:
				return
			restored_action_count = data["action_count"]
		TYPE_FLOAT:
			var float_action_count: float = data["action_count"]
			if (
				not is_finite(float_action_count)
				or float_action_count < 0.0
				or float_action_count != floor(float_action_count)
			):
				return
			restored_action_count = int(float_action_count)
		_:
			return
	if typeof(data["flags"]) != TYPE_DICTIONARY:
		return
	if typeof(data["completed_duties"]) != TYPE_ARRAY:
		return
	if typeof(data["applied_interactions"]) != TYPE_ARRAY:
		return
	if typeof(data["triggered_thresholds"]) != TYPE_ARRAY:
		return

	var restored_flags_data: Dictionary = data["flags"]
	for key in restored_flags_data:
		if typeof(key) != TYPE_STRING or typeof(restored_flags_data[key]) != TYPE_BOOL:
			return

	var restored_completed_data: Array = data["completed_duties"]
	var restored_applied_data: Array = data["applied_interactions"]
	var restored_triggered_data: Array = data["triggered_thresholds"]
	for value in restored_completed_data:
		if typeof(value) != TYPE_STRING:
			return
	for value in restored_applied_data:
		if typeof(value) != TYPE_STRING:
			return
	for value in restored_triggered_data:
		if typeof(value) != TYPE_STRING:
			return

	var restored_flags: Dictionary = restored_flags_data.duplicate(true)
	var restored_completed: Array[String] = []
	var restored_applied: Array[String] = []
	var restored_triggered: Array[String] = []
	restored_completed.assign(restored_completed_data.duplicate(true))
	restored_applied.assign(restored_applied_data.duplicate(true))
	restored_triggered.assign(restored_triggered_data.duplicate(true))

	action_count = restored_action_count
	flags = restored_flags
	completed_duties = restored_completed
	applied_interactions = restored_applied
	triggered_thresholds = restored_triggered


func _event(result: InteractionResult, error: String, threshold_id: String) -> Dictionary:
	return {
		"error": error,
		"interaction_id": result.interaction_id,
		"advances_time": result.advances_time,
		"action_count": action_count,
		"set_flags": result.set_flags.duplicate(),
		"complete_duties": result.complete_duties.duplicate(),
		"grant_clues": result.grant_clues.duplicate(),
		"text": result.text,
		"threshold_id": threshold_id,
	}
