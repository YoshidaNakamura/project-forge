extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const EvidenceRegistry := preload("res://scripts/evidence/evidence_registry.gd")


func run(a) -> void:
	_test_collection_and_review(a)
	_test_actual_content_defaults(a)
	_test_ownership(a)
	_test_committed_event_action_validation(a)
	_test_json_round_trip(a)
	_test_transactional_restore(a)
	_test_forged_metadata_restore(a)
	_test_restore_outlives_a_rewrite(a)
	_test_reconfigure(a)


func _test_collection_and_review(a) -> void:
	var registry := EvidenceRegistry.new()
	var clues: Array = _clues()
	clues[1]["valid_for_report"] = false
	registry.configure(clues)
	var first_grants: Array = ["seal_marks", "unknown_clue"]
	registry.apply_committed_event({"action_count": 1, "grant_clues": first_grants})
	first_grants.append("camera_2314")
	registry.apply_committed_event({"action_count": 2, "grant_clues": ["seal_marks"]})

	a.equals(
		registry.collected_ids(),
		["seal_marks"],
		"Duplicate and unknown grants should not add records"
	)
	var seal: Dictionary = registry.get_record("seal_marks")
	a.equals(seal["collected_at_action"], 1, "Duplicate grants should retain first action")
	a.equals(seal["source"]["id"], "seal_c17", "Collection should retain provenance")
	a.equals(seal["reviewed"], false, "New clues should begin unreviewed")
	a.equals(
		registry.unreviewed_ids(),
		["seal_marks"],
		"Unreviewed IDs should include collected clues"
	)
	a.equals(registry.mark_reviewed("seal_marks"), true, "Collected clue should be reviewable")
	a.equals(registry.mark_reviewed("seal_marks"), true, "Review should be idempotent")
	a.equals(registry.mark_reviewed("camera_2314"), false, "Uncollected clue cannot be reviewed")
	a.equals(registry.unreviewed_ids(), [], "Reviewed clue should leave unreviewed IDs")
	a.equals(registry.get_record("unknown_clue"), {}, "Unknown record lookup should be empty")

	registry.apply_committed_event({"action_count": 3, "grant_clues": ["camera_2314"]})
	a.equals(
		registry.collected_ids(),
		["camera_2314", "seal_marks"],
		"Collected IDs should be sorted"
	)
	a.equals(
		registry.get_record("camera_2314")["valid_for_report"],
		false,
		"An explicit report validity false should be retained"
	)
	# camera_2314 was granted here with valid_for_report false, which makes it
	# decorative (spec section 11): it has no board node, so there is nothing to
	# review it ON, and the submit warning must not name a chore that cannot be
	# done. Decorative clues therefore never appear in unreviewed_ids.
	a.equals(
		registry.unreviewed_ids(),
		[],
		"Decorative evidence is not awaiting review"
	)


func _test_actual_content_defaults(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "Actual chapter content should load")
	if not loaded.get("ok", false):
		return
	var registry := EvidenceRegistry.new()
	registry.configure(loaded["value"]["clues"])
	for clue in loaded["value"]["clues"]:
		registry.apply_committed_event({
			"action_count": 1,
			"grant_clues": [clue["id"]],
		})
		# Core clues default to report-valid; the optional side-channel clues
		# author themselves decorative (spec section 11). The record keeps
		# whichever the chapter said.
		a.equals(
			registry.get_record(clue["id"])["valid_for_report"],
			bool(clue.get("valid_for_report", true)),
			"Clue %s should keep its authored report validity" % clue["id"]
		)


func _test_ownership(a) -> void:
	var clues: Array = _clues()
	var registry := EvidenceRegistry.new()
	registry.configure(clues)
	clues[0]["source"]["id"] = "caller_changed_source"
	clues[0]["valid_for_report"] = false
	clues.append(_clue("caller_clue", "caller_source"))

	var event: Dictionary = {"action_count": 4, "grant_clues": ["seal_marks"]}
	registry.apply_committed_event(event)
	registry.apply_committed_event({"action_count": 4, "grant_clues": ["caller_clue"]})
	event["grant_clues"].append("camera_2314")
	a.equals(
		registry.collected_ids(),
		["seal_marks"],
		"Configure and committed event inputs should be defensively copied"
	)
	a.equals(
		registry.get_record("seal_marks")["valid_for_report"],
		true,
		"Configure mutation should not alter authored report validity"
	)

	var returned: Dictionary = registry.get_record("seal_marks")
	returned["source"]["id"] = "mutated_return"
	returned["reviewed"] = true
	a.equals(
		registry.get_record("seal_marks")["source"]["id"],
		"seal_c17",
		"get_record should deep copy nested state"
	)
	a.equals(
		registry.get_record("seal_marks")["reviewed"],
		false,
		"get_record mutation should not alter review state"
	)

	var saved: Dictionary = registry.snapshot()
	saved["records"]["seal_marks"]["source"]["id"] = "mutated_snapshot"
	a.equals(
		registry.get_record("seal_marks")["source"]["id"],
		"seal_c17",
		"Snapshot should deep copy records"
	)

	var restore_input: Dictionary = {
		"records": {
			"camera_2314": {
				"id": "camera_2314",
				"source": {
					"kind": "object",
					"id": "surveillance_station",
					"label": "surveillance_station",
				},
				"collected_at_action": 7,
				"reviewed": true,
				"valid_for_report": true,
			},
		},
	}
	registry.restore(restore_input)
	restore_input["records"]["camera_2314"]["source"]["id"] = "mutated_restore"
	restore_input["records"]["camera_2314"]["reviewed"] = false
	a.equals(
		registry.get_record("camera_2314")["source"]["id"],
		"surveillance_station",
		"Restore should deep copy nested source"
	)
	a.equals(
		registry.get_record("camera_2314")["reviewed"],
		true,
		"Restore should not retain caller records"
	)


func _test_committed_event_action_validation(a) -> void:
	var registry := EvidenceRegistry.new()
	registry.configure(_clues())
	var invalid_actions: Array = [null, "1", -1, 1.5, NAN, INF]
	for index in invalid_actions.size():
		var event: Dictionary = {"grant_clues": ["seal_marks", "camera_2314"]}
		if index > 0:
			event["action_count"] = invalid_actions[index]
		registry.apply_committed_event(event)
		a.equals(
			registry.collected_ids(),
			[],
			"Invalid committed action %d should ignore the whole event" % index
		)

	registry.apply_committed_event({
		"action_count": 4.0,
		"grant_clues": ["seal_marks", "camera_2314"],
	})
	a.equals(
		registry.collected_ids(),
		["camera_2314", "seal_marks"],
		"Integer-valued float action should collect all grants"
	)
	a.equals(
		registry.get_record("seal_marks")["collected_at_action"],
		4,
		"Committed action should normalize to int"
	)
	a.equals(
		registry.get_record("camera_2314")["collected_at_action"],
		4,
		"One normalized action should apply to every grant"
	)


func _test_json_round_trip(a) -> void:
	var original := EvidenceRegistry.new()
	original.configure(_clues())
	original.apply_committed_event({"action_count": 6, "grant_clues": ["seal_marks"]})
	original.mark_reviewed("seal_marks")
	var saved: Dictionary = original.snapshot()
	var parsed: Variant = JSON.parse_string(JSON.stringify(saved))
	a.equals(typeof(parsed), TYPE_DICTIONARY, "Registry snapshot JSON should parse")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	a.equals(
		typeof(parsed["records"]["seal_marks"]["collected_at_action"]),
		TYPE_FLOAT,
		"JSON should normalize collection action to float"
	)

	var restored := EvidenceRegistry.new()
	restored.configure(_clues())
	restored.restore(parsed)
	a.equals(restored.snapshot(), saved, "JSON snapshot should restore exact registry state")
	var record: Dictionary = restored.get_record("seal_marks")
	a.equals(record["reviewed"], true, "JSON restore should retain review state")
	a.equals(record["source"]["id"], "seal_c17", "JSON restore should retain provenance")
	a.equals(record["collected_at_action"], 6, "JSON restore should normalize action to int")


func _test_transactional_restore(a) -> void:
	var registry := EvidenceRegistry.new()
	registry.configure(_clues())
	registry.apply_committed_event({"action_count": 2, "grant_clues": ["seal_marks"]})
	var baseline: Dictionary = registry.snapshot()
	var valid_record: Dictionary = baseline["records"]["seal_marks"].duplicate(true)
	var malformed: Array = [
		{},
		{"records": []},
		{"records": {"seal_marks": []}},
		{"records": {"unknown": valid_record}},
		{"records": {"seal_marks": _record("camera_2314", 2, false, true)}},
		{"records": {"seal_marks": _without(valid_record, "id")}},
		{"records": {"seal_marks": _with(valid_record, "id", 7)}},
		{"records": {"seal_marks": _without(valid_record, "source")}},
		{"records": {"seal_marks": _with(valid_record, "source", [])}},
		{"records": {"seal_marks": _without(valid_record, "collected_at_action")}},
		{"records": {"seal_marks": _with(valid_record, "collected_at_action", -1)}},
		{"records": {"seal_marks": _with(valid_record, "collected_at_action", 1.5)}},
		{"records": {"seal_marks": _with(valid_record, "collected_at_action", NAN)}},
		{"records": {"seal_marks": _with(valid_record, "collected_at_action", INF)}},
		{"records": {"seal_marks": _without(valid_record, "reviewed")}},
		{"records": {"seal_marks": _with(valid_record, "reviewed", "false")}},
		{"records": {"seal_marks": _without(valid_record, "valid_for_report")}},
		{"records": {"seal_marks": _with(valid_record, "valid_for_report", 1)}},
		{"records": {7: valid_record}},
		{
			"records": {
				"seal_marks": valid_record,
				"camera_2314": _record("camera_2314", -1, false, true),
			},
		},
	]
	for index in malformed.size():
		registry.restore(malformed[index])
		a.equals(
			registry.snapshot(),
			baseline,
			"Malformed registry restore %d should be transactional" % index
		)


func _test_forged_metadata_restore(a) -> void:
	var registry := EvidenceRegistry.new()
	registry.configure(_clues())
	registry.apply_committed_event({"action_count": 2, "grant_clues": ["seal_marks"]})
	var baseline: Dictionary = registry.snapshot()

	var forged_source: Dictionary = baseline.duplicate(true)
	forged_source["records"]["seal_marks"]["source"]["id"] = "forged_source"
	registry.restore(forged_source)
	a.equals(
		registry.snapshot(),
		baseline,
		"Forged source should reject the entire restore transaction"
	)

	var forged_validity: Dictionary = baseline.duplicate(true)
	forged_validity["records"]["seal_marks"]["valid_for_report"] = false
	registry.restore(forged_validity)
	a.equals(
		registry.snapshot(),
		baseline,
		"Forged report validity should reject the entire restore transaction"
	)


## A mid-shift checkpoint outlives a rewrite of the clue it holds: the
## source's label, the slots, the title are the writer's to change between
## builds (R3-01 moved camera_2314 to SEQUENCE; cont. 93 renamed the dosing
## station's label). Only the provenance - the source's kind and id - has to
## agree, and the restored record wears the new words.
func _test_restore_outlives_a_rewrite(a) -> void:
	var registry := EvidenceRegistry.new()
	registry.configure(_clues())
	registry.apply_committed_event({"action_count": 3, "grant_clues": ["seal_marks", "camera_2314"]})
	registry.mark_reviewed("seal_marks")
	var saved: Dictionary = registry.snapshot()

	var rewritten: Array = _clues()
	rewritten[0]["title"] = "Seal C-17, rebuilt after the fact"
	rewritten[0]["source"]["label"] = "Seal C-17 (west face)"
	rewritten[0]["slots"] = ["actor", "sequence"]
	rewritten[1]["slots"] = ["sequence"]
	rewritten[1]["source"]["label"] = "Surveillance station"
	var next := EvidenceRegistry.new()
	next.configure(rewritten)
	next.restore(saved)
	a.equals(next.collected_ids(), ["camera_2314", "seal_marks"], "Both records survive the rewrite")
	var seal: Dictionary = next.get_record("seal_marks")
	a.equals(seal.get("reviewed"), true, "and keep their review state")
	a.equals(seal.get("collected_at_action"), 3, "and when they were found")
	a.equals(seal.get("source", {}).get("label"), "Seal C-17 (west face)", "wearing the source's new label")
	a.equals(seal.get("source", {}).get("id"), "seal_c17", "over the same provenance")

	# A different provenance is still another clue, not a rewrite.
	var moved: Array = _clues()
	moved[0]["source"]["id"] = "seal_c18"
	var other := EvidenceRegistry.new()
	other.configure(moved)
	other.restore(saved)
	a.equals(other.collected_ids(), [], "A record from another source does not restore")
	var rekinded: Array = _clues()
	rekinded[0]["source"]["kind"] = "terminal"
	var third := EvidenceRegistry.new()
	third.configure(rekinded)
	third.restore(saved)
	a.equals(third.collected_ids(), [], "nor one from another kind of source")


func _test_reconfigure(a) -> void:
	var registry := EvidenceRegistry.new()
	registry.configure(_clues())
	registry.apply_committed_event({"action_count": 1, "grant_clues": ["seal_marks"]})
	var replacement: Array = [_clue("replacement", "replacement_source")]
	registry.configure(replacement)
	replacement[0]["source"]["id"] = "caller_changed_replacement"
	a.equals(registry.collected_ids(), [], "Reconfigure should clear runtime records")
	registry.apply_committed_event({
		"action_count": 2,
		"grant_clues": ["seal_marks", "replacement"],
	})
	a.equals(
		registry.collected_ids(),
		["replacement"],
		"Reconfigure should replace definitions"
	)
	a.equals(
		registry.get_record("replacement")["source"]["id"],
		"replacement_source",
		"Replacement definitions should be deep copied"
	)


func _clues() -> Array:
	return [
		_clue("seal_marks", "seal_c17"),
		_clue("camera_2314", "surveillance_station"),
	]


func _clue(id: String, source_id: String) -> Dictionary:
	return {
		"id": id,
		"title": id,
		"body": "Actual-shaped clue body.",
		"source": {"kind": "object", "id": source_id, "label": source_id},
		"node_type": "Evidence",
		"supports": ["supports"],
		"slots": ["sequence"],
	}


func _record(id: String, action: Variant, reviewed: Variant, valid: Variant) -> Dictionary:
	return {
		"id": id,
		"source": {"kind": "object", "id": "source", "label": "Source"},
		"collected_at_action": action,
		"reviewed": reviewed,
		"valid_for_report": valid,
	}


func _without(record: Dictionary, field: String) -> Dictionary:
	var changed: Dictionary = record.duplicate(true)
	changed.erase(field)
	return changed


func _with(record: Dictionary, field: String, value: Variant) -> Dictionary:
	var changed: Dictionary = record.duplicate(true)
	changed[field] = value
	return changed
