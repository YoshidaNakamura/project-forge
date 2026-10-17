extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const EvidenceRegistry := preload("res://scripts/evidence/evidence_registry.gd")
const CaseBoardState := preload("res://scripts/board/case_board_state.gd")
const ReportService := preload("res://scripts/report/report_service.gd")


func run(a) -> void:
	_test_class_exists(a)
	_test_canonical_submit(a)
	_test_plausible_wrong_submit(a)
	_test_reject_without_locking(a)
	_test_can_submit_no_mutation(a)
	_test_snapshot_restore_and_reconfigure(a)
	_test_configure_ownership(a)


func _test_class_exists(a) -> void:
	var service = ReportService.new()
	a.is_true(service is RefCounted, "ReportService should exist and extend RefCounted")


func _test_canonical_submit(a) -> void:
	var setup: Dictionary = _canonical_setup()
	if setup.is_empty():
		a.is_true(false, "Canonical setup should load chapter content")
		return
	var service = setup["service"]
	var board = setup["board"]
	var evidence = setup["evidence"]

	var result: Dictionary = service.submit("command_coverup", board, evidence)
	a.equals(result.get("ok"), true, "Canonical command_coverup should submit")
	a.equals(
		result.get("player_feedback"),
		"Report submitted.",
		"Canonical submit feedback should be exact"
	)
	a.equals(result.get("hypothesis_id"), "command_coverup", "Submit should lock hypothesis id")
	a.is_true(not result.has("is_canonical"), "Submit must not expose is_canonical")
	a.is_true(not result.has("correct"), "Submit must not expose correct")
	a.is_true(not result.has("correctness"), "Submit must not expose correctness")

	var second: Dictionary = service.submit("command_coverup", board, evidence)
	a.equals(second.get("ok"), false, "Second submit should be rejected")
	a.equals(
		second.get("error"),
		"report already submitted",
		"Second submit should report already submitted"
	)
	a.equals(
		service.snapshot(),
		{"submitted_hypothesis": "command_coverup"},
		"Rejected second submit should leave locked report unchanged"
	)


func _test_plausible_wrong_submit(a) -> void:
	var setup: Dictionary = _wrong_setup()
	if setup.is_empty():
		a.is_true(false, "Wrong-path setup should load chapter content")
		return
	var service = setup["service"]
	var result: Dictionary = service.submit(
		"mara_sabotage",
		setup["board"],
		setup["evidence"]
	)
	a.equals(result.get("ok"), true, "Plausible wrong mara_sabotage should submit")
	a.equals(
		result.get("player_feedback"),
		"Report submitted.",
		"Wrong-path feedback should match canonical"
	)
	a.is_true(not result.has("is_canonical"), "Wrong-path submit must not expose is_canonical")
	a.is_true(not result.has("correct"), "Wrong-path submit must not expose correct")
	a.is_true(not result.has("correctness"), "Wrong-path submit must not expose correctness")


func _test_reject_without_locking(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "Chapter should load for reject checks")
	if not loaded.get("ok", false):
		return
	var chapter: Dictionary = loaded["value"]
	var service = ReportService.new()
	service.configure(chapter["reports"])
	var board = CaseBoardState.new()
	board.configure(chapter["board"])
	var evidence = EvidenceRegistry.new()
	evidence.configure(chapter["clues"])

	var unknown: Dictionary = service.submit("unknown_hypothesis", board, evidence)
	a.equals(unknown.get("ok"), false, "Unknown hypothesis should reject")
	a.equals(
		service.snapshot()["submitted_hypothesis"],
		"",
		"Unknown hypothesis should not lock"
	)

	_place_canonical(board)
	var insufficient: Dictionary = service.submit("command_coverup", board, evidence)
	a.equals(insufficient.get("ok"), false, "Insufficient slots should reject")
	a.equals(
		service.snapshot()["submitted_hypothesis"],
		"",
		"Insufficient slots should not lock"
	)

	board.place_node("sequence", "command_access")
	evidence.apply_committed_event({"action_count": 5, "grant_clues": ["camera_2314"]})
	var missing_clue: Dictionary = service.submit("command_coverup", board, evidence)
	a.equals(missing_clue.get("ok"), false, "Missing required clue should reject")
	a.equals(
		service.snapshot()["submitted_hypothesis"],
		"",
		"Missing required clue should not lock"
	)

	var clues: Array = chapter["clues"].duplicate(true)
	for clue in clues:
		if clue["id"] == "command_access":
			clue["valid_for_report"] = false
	var invalid_evidence := EvidenceRegistry.new()
	invalid_evidence.configure(clues)
	invalid_evidence.apply_committed_event({
		"action_count": 5,
		"grant_clues": ["camera_2314", "command_access"],
	})
	var invalid: Dictionary = service.submit("command_coverup", board, invalid_evidence)
	a.equals(invalid.get("ok"), false, "invalid_for_report evidence should reject")
	a.equals(
		service.snapshot()["submitted_hypothesis"],
		"",
		"invalid_for_report evidence should not lock"
	)


func _test_can_submit_no_mutation(a) -> void:
	var setup: Dictionary = _canonical_setup()
	if setup.is_empty():
		a.is_true(false, "Canonical setup should load for can_submit mutation check")
		return
	var service = setup["service"]
	var board = setup["board"]
	var evidence = setup["evidence"]
	var board_before: Dictionary = board.snapshot()
	var evidence_before: Dictionary = evidence.snapshot()
	var report_before: Dictionary = service.snapshot()
	var eligibility: Dictionary = service.can_submit("command_coverup", board, evidence)
	a.equals(eligibility, {"ok": true}, "Canonical setup should be eligible")
	a.equals(board.snapshot(), board_before, "can_submit must not mutate board")
	a.equals(evidence.snapshot(), evidence_before, "can_submit must not mutate evidence")
	a.equals(service.snapshot(), report_before, "can_submit must not mutate report service")


func _test_snapshot_restore_and_reconfigure(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "Chapter should load for restore checks")
	if not loaded.get("ok", false):
		return
	var chapter: Dictionary = loaded["value"]
	var service = ReportService.new()
	service.configure(chapter["reports"].duplicate(true))
	service.restore({"submitted_hypothesis": "command_coverup"})
	a.equals(
		service.snapshot(),
		{"submitted_hypothesis": "command_coverup"},
		"Valid restore should accept configured report id"
	)
	var saved: Dictionary = service.snapshot()
	saved["submitted_hypothesis"] = "mutated"
	a.equals(
		service.snapshot()["submitted_hypothesis"],
		"command_coverup",
		"Snapshot should defensively copy submitted hypothesis"
	)

	var parsed: Variant = JSON.parse_string(JSON.stringify({"submitted_hypothesis": ""}))
	a.equals(typeof(parsed), TYPE_DICTIONARY, "Empty submission JSON should parse")
	service.restore(parsed)
	a.equals(
		service.snapshot(),
		{"submitted_hypothesis": ""},
		"Empty submitted_hypothesis JSON restore should work"
	)
	service.restore({"submitted_hypothesis": "mara_sabotage"})
	var locked: Dictionary = service.snapshot()
	var parsed_locked: Variant = JSON.parse_string(JSON.stringify(locked))
	service.restore({"submitted_hypothesis": ""})
	service.restore(parsed_locked)
	a.equals(
		service.snapshot(),
		locked,
		"JSON roundtrip restore should restore locked hypothesis"
	)

	var baseline: Dictionary = service.snapshot()
	var malformed: Array = [
		{},
		{"submitted_hypothesis": 7},
		{"submitted_hypothesis": "unknown_report"},
		{"submitted_hypothesis": null},
	]
	for index in malformed.size():
		service.restore(malformed[index])
		a.equals(
			service.snapshot(),
			baseline,
			"Malformed report restore %d should be transactional" % index
		)

	var fresh: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(fresh.get("ok", false), "Fresh chapter load should succeed for reconfigure")
	if not fresh.get("ok", false):
		return
	service.configure(fresh["value"]["reports"].duplicate(true))
	a.equals(
		service.snapshot(),
		{"submitted_hypothesis": ""},
		"Reconfigure should clear submission"
	)


func _test_configure_ownership(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "Chapter should load for ownership checks")
	if not loaded.get("ok", false):
		return
	var reports: Array = loaded["value"]["reports"].duplicate(true)
	var service = ReportService.new()
	service.configure(reports)

	var setup: Dictionary = _canonical_setup()
	if setup.is_empty():
		a.is_true(false, "Canonical setup should load for ownership checks")
		return
	var board = setup["board"]
	var evidence = setup["evidence"]

	reports[0]["id"] = "caller_mutated"
	reports[0]["required_clues"].clear()
	reports[0]["required_clues"].append("nonexistent_clue")
	reports[0]["required_slots"].clear()
	reports[0]["required_slots"].append("nonexistent_slot")

	var original: Dictionary = service.can_submit("command_coverup", board, evidence)
	a.equals(
		original,
		{"ok": true},
		"Caller nested mutations must not change configured original eligibility"
	)
	var mutated: Dictionary = service.can_submit("caller_mutated", board, evidence)
	a.equals(mutated.get("ok"), false, "Mutated caller id should not become configured")
	a.equals(
		mutated.get("error"),
		"unknown hypothesis",
		"Mutated caller id should be unknown hypothesis"
	)

	var fresh: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(fresh.get("ok", false), "Fresh chapter load should succeed after ownership mutation")
	if not fresh.get("ok", false):
		return
	service.configure(fresh["value"]["reports"].duplicate(true))
	a.equals(
		service.can_submit("command_coverup", board, evidence),
		{"ok": true},
		"Reconfigure from fresh content should restore original hypothesis"
	)
	a.equals(
		service.can_submit("caller_mutated", board, evidence).get("error"),
		"unknown hypothesis",
		"Mutated caller array must not affect reconfigured service"
	)


func _canonical_setup() -> Dictionary:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	if not loaded.get("ok", false):
		return {}
	var chapter: Dictionary = loaded["value"]
	var board = CaseBoardState.new()
	board.configure(chapter["board"])
	_place_canonical(board)
	board.place_node("sequence", "command_access")
	var evidence = EvidenceRegistry.new()
	evidence.configure(chapter["clues"])
	evidence.apply_committed_event({
		"action_count": 5,
		"grant_clues": ["camera_2314", "command_access"],
	})
	var service = ReportService.new()
	service.configure(chapter["reports"])
	return {"service": service, "board": board, "evidence": evidence}


func _wrong_setup() -> Dictionary:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	if not loaded.get("ok", false):
		return {}
	var chapter: Dictionary = loaded["value"]
	var board = CaseBoardState.new()
	board.configure(chapter["board"])
	board.place_node("actor", "mara")
	board.place_node("actor", "manifest_override")
	board.place_node("sequence", "seal_marks")
	board.place_node("sequence", "time_2314")
	board.place_node("motive", "manifest_override")
	var evidence = EvidenceRegistry.new()
	evidence.configure(chapter["clues"])
	evidence.apply_committed_event({
		"action_count": 5,
		"grant_clues": ["seal_marks", "manifest_override", "camera_2314"],
	})
	var service = ReportService.new()
	service.configure(chapter["reports"])
	return {"service": service, "board": board, "evidence": evidence}


func _place_canonical(board) -> void:
	board.place_node("actor", "command_access")
	board.place_node("sequence", "time_2314")
	board.place_node("motive", "command_access")
