extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const EvidenceRegistry := preload("res://scripts/evidence/evidence_registry.gd")
const CaseBoardState := preload("res://scripts/board/case_board_state.gd")


func run(a) -> void:
	_test_class_exists(a)
	_test_configure_from_chapter(a)
	_test_place_node_rules(a)
	_test_remove_node_rules(a)
	_test_add_relation_rules(a)
	_test_required_slots_filled(a)
	_test_required_slots_unique_evidence(a)
	_test_snapshot_and_json_restore(a)
	_test_transactional_restore(a)
	_test_reconfigure_and_ownership(a)


func _test_class_exists(a) -> void:
	var board := CaseBoardState.new()
	a.is_true(board is RefCounted, "CaseBoardState should exist and extend RefCounted")


func _test_configure_from_chapter(a) -> void:
	var board = _configured_board()
	a.equals(board.node_count(), 6, "Current chapter board should expose 6 nodes")


func _test_place_node_rules(a) -> void:
	var board = _configured_board()
	# A person is context, not evidence: ACTOR takes evidence only (R4-17).
	a.equals(board.place_node("actor", "mara"), false, "actor should reject Person")
	a.equals(
		board.place_node("actor", "command_access"),
		true,
		"actor should accept command_access"
	)
	a.equals(board.place_node("actor", "manifest_override"), true, "actor should accept a second card")
	a.equals(board.place_node("actor", "bay_c"), false, "actor should reject Place node")
	a.equals(board.place_node("sequence", "mara"), false, "sequence should reject Person")
	a.equals(board.place_node("unknown_slot", "mara"), false, "unknown slot should reject")
	a.equals(board.place_node("actor", "unknown_node"), false, "unknown node should reject")
	a.equals(
		board.place_node("actor", "command_access"),
		true,
		"duplicate valid placement should be idempotent"
	)
	var snap: Dictionary = board.snapshot()
	a.equals(
		snap["placements"]["actor"],
		["command_access", "manifest_override"],
		"Idempotent place should not duplicate nodes"
	)


func _test_remove_node_rules(a) -> void:
	var board = _configured_board()
	a.is_true(board.place_node("actor", "command_access"), "Evidence should be placeable in actor")
	a.is_true(board.is_placed("actor", "command_access"), "is_placed should see a placed node")
	a.is_true(board.remove_node("actor", "command_access"), "A placed node should be removable")
	a.is_true(not board.is_placed("actor", "command_access"), "Removed node should no longer be placed")
	a.is_true(
		not board.snapshot().get("placements", {}).has("actor"),
		"Emptying a slot should drop it from placements, not leave an empty array"
	)
	a.is_true(not board.remove_node("actor", "command_access"), "Removing an absent node should fail")
	a.is_true(not board.remove_node("nope", "command_access"), "Removing from an unknown slot should fail")
	a.is_true(board.place_node("actor", "command_access"), "A removed node should be placeable again")
	a.is_true(board.place_node("sequence", "time_2314"), "Second slot should accept Time")
	a.is_true(board.place_node("sequence", "seal_marks"), "Second slot should accept Evidence")
	a.is_true(board.remove_node("sequence", "time_2314"), "Removing one entry should succeed")
	a.is_true(
		board.is_placed("sequence", "seal_marks"),
		"Removing one entry must not disturb the rest of the slot"
	)


func _test_add_relation_rules(a) -> void:
	var board = _configured_board()
	a.equals(
		board.add_relation("mara", "was_at", "bay_c"),
		true,
		"Authored mara-was_at-bay_c should be accepted"
	)
	a.equals(
		board.add_relation("mara", "authorized", "bay_c"),
		false,
		"Unauthored mara-authorized-bay_c should be rejected"
	)
	a.equals(
		board.add_relation("mara", "was_at", "bay_c"),
		true,
		"Duplicate authored relation should be idempotent"
	)
	var snap: Dictionary = board.snapshot()
	a.equals(snap["relations"].size(), 1, "Duplicate relation should not duplicate state")
	a.equals(
		snap["relations"][0],
		{"from": "mara", "relation": "was_at", "to": "bay_c"},
		"Stored relation should match authored candidate"
	)


func _test_required_slots_filled(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "Chapter should load for required-slot checks")
	if not loaded.get("ok", false):
		return
	var chapter: Dictionary = loaded["value"]
	var board := CaseBoardState.new()
	board.configure(chapter["board"])
	var evidence := EvidenceRegistry.new()
	evidence.configure(chapter["clues"])
	var required: Array = ["actor", "sequence", "motive"]

	a.equals(
		board.required_slots_filled(required, evidence),
		false,
		"Empty placements should fail required slots"
	)

	board.place_node("actor", "command_access")
	board.place_node("sequence", "time_2314")
	board.place_node("motive", "command_access")
	a.equals(
		board.required_slots_filled(required, evidence),
		false,
		"Insufficient sequence evidence should fail"
	)

	board.place_node("sequence", "command_access")
	a.equals(
		board.required_slots_filled(required, evidence),
		false,
		"Uncollected evidence should fail required slots"
	)

	evidence.apply_committed_event({
		"action_count": 5,
		"grant_clues": ["camera_2314", "command_access"],
	})
	a.equals(
		board.required_slots_filled(required, evidence),
		true,
		"Canonical placements should pass with collected valid evidence"
	)

	a.equals(
		board.required_slots_filled(["unknown_slot"], evidence),
		false,
		"Unknown required slot should reject"
	)

	var board_person := CaseBoardState.new()
	board_person.configure(chapter["board"])
	board_person.place_node("actor", "mara")
	board_person.place_node("sequence", "time_2314")
	board_person.place_node("sequence", "command_access")
	board_person.place_node("motive", "command_access")
	a.equals(
		board_person.required_slots_filled(required, evidence),
		false,
		"Non-evidence nodes should not count toward slot minimum"
	)


func _test_required_slots_unique_evidence(a) -> void:
	var board = CaseBoardState.new()
	board.configure({
		"nodes": [
			{
				"id": "evidence_a",
				"type": "Evidence",
				"label": "A",
				"evidence_id": "shared_clue",
			},
			{
				"id": "evidence_b",
				"type": "Evidence",
				"label": "B",
				"evidence_id": "shared_clue",
			},
		],
		"slots": [
			{
				"id": "sequence",
				"prompt": "sequence",
				"accepts": ["Evidence"],
				"minimum": 2,
			},
		],
		"allowed_relations": [],
	})
	var evidence = EvidenceRegistry.new()
	evidence.configure([
		{
			"id": "shared_clue",
			"title": "shared",
			"body": "shared",
			"source": {"kind": "object", "id": "src", "label": "src"},
			"node_type": "Evidence",
			"supports": [],
			"slots": ["sequence"],
		},
	])
	evidence.apply_committed_event({"action_count": 1, "grant_clues": ["shared_clue"]})
	a.equals(board.place_node("sequence", "evidence_a"), true, "First shared-evidence node should place")
	a.equals(board.place_node("sequence", "evidence_b"), true, "Second shared-evidence node should place")
	a.equals(
		board.required_slots_filled(["sequence"], evidence),
		false,
		"Distinct evidence count should ignore duplicate evidence_id placements"
	)


func _test_snapshot_and_json_restore(a) -> void:
	var board = _configured_board()
	board.place_node("actor", "command_access")
	board.place_node("sequence", "time_2314")
	board.place_node("sequence", "command_access")
	board.add_relation("mara", "was_at", "bay_c")
	var saved: Dictionary = board.snapshot()
	saved["placements"]["actor"].append("mara")
	saved["relations"].append({"from": "x", "relation": "y", "to": "z"})
	var again: Dictionary = board.snapshot()
	a.equals(
		again["placements"]["actor"],
		["command_access"],
		"Snapshot should defensively copy placements"
	)
	a.equals(again["relations"].size(), 1, "Snapshot should defensively copy relations")

	var parsed: Variant = JSON.parse_string(JSON.stringify(again))
	a.equals(typeof(parsed), TYPE_DICTIONARY, "Board snapshot JSON should parse")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var restored = _configured_board()
	restored.place_node("motive", "manifest_override")
	restored.restore(parsed)
	a.equals(
		restored.snapshot(),
		again,
		"JSON snapshot should restore exact board runtime state"
	)


func _test_transactional_restore(a) -> void:
	var board = _configured_board()
	board.place_node("actor", "command_access")
	board.add_relation("mara", "was_at", "bay_c")
	var baseline: Dictionary = board.snapshot()
	var malformed: Array = [
		{},
		{"placements": [], "relations": []},
		{"placements": {}, "relations": {}},
		{"placements": {"unknown": ["mara"]}, "relations": []},
		{"placements": {"actor": ["unknown_node"]}, "relations": []},
		{"placements": {"actor": "mara"}, "relations": []},
		{"placements": {"actor": ["mara", "mara"]}, "relations": []},
		{"placements": {"actor": ["bay_c"]}, "relations": []},
		{
			"placements": {},
			"relations": [{"from": "mara", "relation": "authorized", "to": "bay_c"}],
		},
		{
			"placements": {},
			"relations": [
				{"from": "mara", "relation": "was_at", "to": "bay_c"},
				{"from": "mara", "relation": "was_at", "to": "bay_c"},
			],
		},
		{"placements": {}, "relations": [{"from": "mara", "relation": "was_at"}]},
		{"placements": {}, "relations": ["mara"]},
		{"placements": {7: ["mara"]}, "relations": []},
		{"placements": {"actor": [7]}, "relations": []},
	]
	for index in malformed.size():
		board.restore(malformed[index])
		a.equals(
			board.snapshot(),
			baseline,
			"Malformed board restore %d should be transactional" % index
		)


func _test_reconfigure_and_ownership(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "Chapter should load for ownership checks")
	if not loaded.get("ok", false):
		return
	var schema: Dictionary = loaded["value"]["board"]
	var board := CaseBoardState.new()
	board.configure(schema)
	board.place_node("actor", "mara")
	board.add_relation("mara", "was_at", "bay_c")
	schema["nodes"].append({
		"id": "caller_node",
		"type": "Person",
		"label": "Caller",
	})
	schema["slots"][0]["accepts"].append("Place")
	a.equals(
		board.place_node("actor", "bay_c"),
		false,
		"Caller schema mutation should not alter configured accepts"
	)
	a.equals(
		board.place_node("actor", "caller_node"),
		false,
		"Caller-added nodes should not become placeable"
	)

	var replacement: Dictionary = schema.duplicate(true)
	replacement["nodes"] = [schema["nodes"][0].duplicate(true)]
	board.configure(replacement)
	a.equals(board.node_count(), 1, "Reconfigure should replace indexed nodes")
	a.equals(
		board.snapshot(),
		{"placements": {}, "relations": []},
		"Reconfigure should clear runtime placements and relations"
	)
	a.equals(
		board.place_node("actor", "command_access"),
		false,
		"Nodes removed by reconfigure should no longer place"
	)


func _configured_board():
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	var board = CaseBoardState.new()
	if loaded.get("ok", false):
		board.configure(loaded["value"]["board"])
	return board
