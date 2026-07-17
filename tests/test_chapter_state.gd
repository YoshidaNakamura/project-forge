extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const ChapterState := preload("res://scripts/core/chapter_state.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")


func run(a) -> void:
	var thresholds: Array = [
		{"at_action": 3, "id": "alarm", "set_flags": ["amber_alarm"]},
		{"at_action": 5, "id": "lockdown", "set_flags": ["red_lockdown"]},
	]
	var state := ChapterState.new()
	state.configure(thresholds)

	var free_read := InteractionResult.new(
		"read_sign", false, [], [], [], "The sign is faded."
	)
	var free_event: Dictionary = state.apply_interaction(free_read)
	a.equals(free_event["action_count"], 0, "A free read should not advance time")
	a.equals(free_event["threshold_id"], "", "A free read should not trigger a threshold")
	a.equals(state.triggered_thresholds, [], "A free read should leave thresholds untouched")

	var log_seal := InteractionResult.new(
		"log_seal",
		true,
		["seal_logged"],
		["seal_check"],
		["seal_marks"],
		"Seal logged."
	)
	var seal_event: Dictionary = state.apply_interaction(log_seal)
	a.equals(seal_event["action_count"], 1, "A meaningful action should advance time once")
	a.equals(seal_event["set_flags"], ["seal_logged"], "Event should return interaction flags")
	a.equals(seal_event["complete_duties"], ["seal_check"], "Event should return completed duties")
	a.equals(seal_event["grant_clues"], ["seal_marks"], "Event should return granted clues")
	a.equals(state.flags, {"seal_logged": true}, "Interaction flags should be applied")

	var before_duplicate: Dictionary = state.snapshot()
	var duplicate_event: Dictionary = state.apply_interaction(log_seal)
	a.equals(
		duplicate_event["error"],
		"interaction already applied",
		"A duplicate should return the exact error"
	)
	a.equals(
		duplicate_event["action_count"],
		1,
		"A duplicate should return the current action count"
	)
	a.equals(state.snapshot(), before_duplicate, "A duplicate should not mutate any state")

	var action_two: Dictionary = state.apply_interaction(_timed("action_two", ["shared_duty"]))
	a.equals(action_two["action_count"], 2, "The second meaningful action should reach two")
	var alarm_event: Dictionary = state.apply_interaction(_timed("action_three", ["shared_duty"]))
	a.equals(alarm_event["action_count"], 3, "The third meaningful action should reach three")
	a.equals(alarm_event["threshold_id"], "alarm", "Alarm should trigger exactly at action three")
	a.is_true(state.flags.get("amber_alarm", false), "Alarm flag should be applied")
	a.equals(
		state.completed_duties.count("shared_duty"),
		1,
		"Duplicate duty IDs across interactions should remain unique"
	)

	var at_alarm_snapshot: Dictionary = state.snapshot()
	var free_at_three: Dictionary = state.apply_interaction(
		InteractionResult.new("free_at_three", false, [], [], [], "Still free.")
	)
	a.equals(free_at_three["threshold_id"], "", "A free action at three should not retrigger alarm")
	a.equals(
		state.triggered_thresholds,
		at_alarm_snapshot["triggered_thresholds"],
		"A free action should not change triggered thresholds"
	)

	var action_four: Dictionary = state.apply_interaction(_timed("action_four"))
	a.equals(action_four["threshold_id"], "", "Action four should not trigger a threshold")
	var lockdown_event: Dictionary = state.apply_interaction(_timed("action_five"))
	a.equals(lockdown_event["action_count"], 5, "The fifth meaningful action should reach five")
	a.equals(
		lockdown_event["threshold_id"],
		"lockdown",
		"Lockdown should trigger exactly at action five"
	)
	a.equals(
		state.triggered_thresholds,
		["alarm", "lockdown"],
		"Thresholds should preserve authored trigger order"
	)
	a.is_true(state.flags.get("red_lockdown", false), "Lockdown flag should be applied")

	_test_from_content(a)
	_test_defensive_copies(a, thresholds)
	_test_transactional_restore(a)
	_test_json_snapshot_restore(a)
	_test_repeated_configure(a)
	_test_snapshot_restore(a, thresholds)


func _test_from_content(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "Actual chapter content should load")
	if not loaded.get("ok", false):
		return
	var first: Dictionary = loaded["value"]["interactions"][0]
	var result := InteractionResult.from_content(first)
	a.equals(result.interaction_id, "log_seal", "Content should map interaction id")
	a.equals(result.advances_time, true, "Content should map advances_time")
	a.equals(result.set_flags, ["seal_logged"], "Content set should map to set_flags")
	a.equals(result.complete_duties, ["seal_check"], "Content should map duties")
	a.equals(result.grant_clues, ["seal_marks"], "Content should map clues")
	a.equals(result.text, first["text"], "Content should map text")


func _test_defensive_copies(a, authored_thresholds: Array) -> void:
	var input_flags: Array[String] = ["owned_flag"]
	var input_duties: Array[String] = ["owned_duty"]
	var input_clues: Array[String] = ["owned_clue"]
	var result := InteractionResult.new(
		"defensive", true, input_flags, input_duties, input_clues, "Copied."
	)
	input_flags.append("caller_flag")
	input_duties.append("caller_duty")
	input_clues.append("caller_clue")
	a.equals(result.set_flags, ["owned_flag"], "Constructor should copy flag input")
	a.equals(result.complete_duties, ["owned_duty"], "Constructor should copy duty input")
	a.equals(result.grant_clues, ["owned_clue"], "Constructor should copy clue input")

	var state := ChapterState.new()
	var local_thresholds: Array = authored_thresholds.duplicate(true)
	state.configure(local_thresholds)
	local_thresholds[0]["set_flags"].append("caller_threshold_flag")
	var event: Dictionary = state.apply_interaction(result)
	event["set_flags"].append("event_flag")
	event["complete_duties"].append("event_duty")
	event["grant_clues"].append("event_clue")
	a.equals(state.flags, {"owned_flag": true}, "Event arrays should not alias state")
	a.equals(state.completed_duties, ["owned_duty"], "Event duties should not alias state")
	a.equals(result.grant_clues, ["owned_clue"], "Event clues should not alias result")

	var snapshot: Dictionary = state.snapshot()
	snapshot["flags"]["snapshot_flag"] = true
	snapshot["completed_duties"].append("snapshot_duty")
	snapshot["applied_interactions"].append("snapshot_interaction")
	snapshot["triggered_thresholds"].append("snapshot_threshold")
	a.is_true(not state.flags.has("snapshot_flag"), "Snapshot flags should be deep copied")
	a.equals(state.completed_duties, ["owned_duty"], "Snapshot duties should be copied")
	a.equals(state.applied_interactions, ["defensive"], "Snapshot interactions should be copied")
	a.equals(state.triggered_thresholds, [], "Snapshot thresholds should be copied")

	var restore_input: Dictionary = {
		"action_count": 2,
		"flags": {"restored": true},
		"completed_duties": ["restored_duty"],
		"applied_interactions": ["restored_interaction"],
		"triggered_thresholds": [],
	}
	state.restore(restore_input)
	restore_input["action_count"] = 99
	restore_input["flags"]["mutated"] = true
	restore_input["completed_duties"].append("mutated_duty")
	restore_input["applied_interactions"].append("mutated_interaction")
	restore_input["triggered_thresholds"].append("mutated_threshold")
	a.equals(state.action_count, 2, "Restore should copy action count")
	a.equals(state.flags, {"restored": true}, "Restore should copy nested flags")
	a.equals(state.completed_duties, ["restored_duty"], "Restore should copy duties")
	a.equals(
		state.applied_interactions,
		["restored_interaction"],
		"Restore should copy interactions"
	)
	a.equals(state.triggered_thresholds, [], "Restore should copy triggered thresholds")
	var restored_alarm: Dictionary = state.apply_interaction(_timed("after_restore"))
	a.equals(
		restored_alarm["threshold_id"],
		"alarm",
		"Configured thresholds should be isolated from caller mutation"
	)
	a.is_true(
		not state.flags.has("caller_threshold_flag"),
		"Configured threshold definitions should be deep copied"
	)


func _test_transactional_restore(a) -> void:
	var state := ChapterState.new()
	state.apply_interaction(
		InteractionResult.new(
			"transaction_baseline",
			true,
			["baseline_flag"],
			["baseline_duty"],
			[],
			"Baseline."
		)
	)
	var baseline: Dictionary = state.snapshot()
	var malformed_payloads: Array = []

	var negative_action_count: Dictionary = baseline.duplicate(true)
	negative_action_count["action_count"] = -1
	malformed_payloads.append(negative_action_count)

	var missing_final_field: Dictionary = baseline.duplicate(true)
	missing_final_field.erase("triggered_thresholds")
	malformed_payloads.append(missing_final_field)

	var wrong_array_type: Dictionary = baseline.duplicate(true)
	wrong_array_type["completed_duties"] = "not an array"
	malformed_payloads.append(wrong_array_type)

	var non_string_element: Dictionary = baseline.duplicate(true)
	non_string_element["applied_interactions"] = [42]
	malformed_payloads.append(non_string_element)

	var invalid_flag_key: Dictionary = baseline.duplicate(true)
	invalid_flag_key["flags"] = {7: true}
	malformed_payloads.append(invalid_flag_key)

	var invalid_flag_value: Dictionary = baseline.duplicate(true)
	invalid_flag_value["flags"] = {"baseline_flag": "true"}
	malformed_payloads.append(invalid_flag_value)

	var fractional_action_count: Dictionary = baseline.duplicate(true)
	fractional_action_count["action_count"] = 1.5
	malformed_payloads.append(fractional_action_count)

	var nan_action_count: Dictionary = baseline.duplicate(true)
	nan_action_count["action_count"] = NAN
	malformed_payloads.append(nan_action_count)

	var infinite_action_count: Dictionary = baseline.duplicate(true)
	infinite_action_count["action_count"] = INF
	malformed_payloads.append(infinite_action_count)

	for index in malformed_payloads.size():
		state.restore(baseline)
		state.restore(malformed_payloads[index])
		a.equals(
			state.snapshot(),
			baseline,
			"Malformed restore payload %d should leave state unchanged" % index
		)

	var valid_restore: Dictionary = {
		"action_count": 4,
		"flags": {"valid_flag": true},
		"completed_duties": ["valid_duty"],
		"applied_interactions": ["valid_interaction"],
		"triggered_thresholds": ["alarm"],
	}
	state.restore(valid_restore)
	valid_restore["flags"]["caller_flag"] = true
	valid_restore["completed_duties"].append("caller_duty")
	valid_restore["applied_interactions"].append("caller_interaction")
	valid_restore["triggered_thresholds"].append("caller_threshold")
	a.equals(
		state.snapshot(),
		{
			"action_count": 4,
			"flags": {"valid_flag": true},
			"completed_duties": ["valid_duty"],
			"applied_interactions": ["valid_interaction"],
			"triggered_thresholds": ["alarm"],
		},
		"Valid restore should remain defensively copied"
	)


func _test_json_snapshot_restore(a) -> void:
	var source := ChapterState.new()
	source.apply_interaction(_timed("json_one", ["json_duty"]))
	source.apply_interaction(
		InteractionResult.new("json_two", true, ["json_flag"], [], [], "JSON two.")
	)
	var source_snapshot: Dictionary = source.snapshot()
	var parsed: Variant = JSON.parse_string(JSON.stringify(source_snapshot))
	a.equals(typeof(parsed), TYPE_DICTIONARY, "JSON snapshot should parse as a Dictionary")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	a.equals(
		typeof(parsed["action_count"]),
		TYPE_FLOAT,
		"JSON should normalize action_count to float"
	)

	var restored := ChapterState.new()
	restored.configure([
		{"at_action": 3, "id": "json_threshold", "set_flags": ["json_threshold_flag"]},
	])
	restored.apply_interaction(_timed("stale_state"))
	restored.restore(parsed)
	a.equals(
		restored.snapshot(),
		source_snapshot,
		"JSON-backed snapshot should restore normalized runtime state"
	)
	var threshold_event: Dictionary = restored.apply_interaction(_timed("json_three"))
	a.equals(
		threshold_event["threshold_id"],
		"json_threshold",
		"Configured thresholds should continue after JSON restore"
	)


func _test_repeated_configure(a) -> void:
	var state := ChapterState.new()
	state.configure([
		{"at_action": 1, "id": "old_threshold", "set_flags": ["old_flag"]},
	])
	var replacement: Array = [
		{"at_action": 2, "id": "new_threshold", "set_flags": ["new_flag"]},
	]
	state.configure(replacement)
	replacement[0]["set_flags"].append("caller_flag")

	var first_event: Dictionary = state.apply_interaction(_timed("configure_one"))
	a.equals(first_event["threshold_id"], "", "Second configure should replace old thresholds")
	a.is_true(not state.flags.has("old_flag"), "Replaced threshold flags should not be applied")
	var second_event: Dictionary = state.apply_interaction(_timed("configure_two"))
	a.equals(second_event["threshold_id"], "new_threshold", "Replacement threshold should trigger")
	a.is_true(state.flags.get("new_flag", false), "Replacement threshold flag should be applied")
	a.is_true(not state.flags.has("caller_flag"), "Replacement thresholds should be copied")


func _test_snapshot_restore(a, authored_thresholds: Array) -> void:
	var original := ChapterState.new()
	original.configure(authored_thresholds)
	original.apply_interaction(_timed("round_trip_one", ["round_trip_duty"]))
	var saved: Dictionary = original.snapshot()

	var restored := ChapterState.new()
	restored.configure(authored_thresholds)
	restored.restore(saved)
	a.equals(restored.snapshot(), saved, "Snapshot and restore should round trip runtime state")
	restored.apply_interaction(_timed("round_trip_two"))
	var threshold_event: Dictionary = restored.apply_interaction(_timed("round_trip_three"))
	a.equals(
		threshold_event["threshold_id"],
		"alarm",
		"Configured thresholds should continue after restore"
	)


func _timed(id: String, duties: Array[String] = []) -> InteractionResult:
	return InteractionResult.new(id, true, [], duties, [], id)
