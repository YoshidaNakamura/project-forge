extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const ChapterState := preload("res://scripts/core/chapter_state.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const EvidenceRegistry := preload("res://scripts/evidence/evidence_registry.gd")
const CaseBoardState := preload("res://scripts/board/case_board_state.gd")
const ReportService := preload("res://scripts/report/report_service.gd")


func run(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(loaded.get("ok", false), "chapter_1.json should load for playthrough")
	if not loaded.get("ok", false):
		return

	var chapter_data: Dictionary = loaded["value"]
	var state := ChapterState.new()
	state.configure(chapter_data["thresholds"])
	var evidence := EvidenceRegistry.new()
	evidence.configure(chapter_data["clues"])

	var interactions: Array = chapter_data["interactions"]
	for index in range(5):
		var event := state.apply_interaction(InteractionResult.from_content(interactions[index]))
		evidence.apply_committed_event(event)

	a.equals(state.action_count, 5, "five pre-report actions committed")
	a.equals(
		_sorted_copy(state.completed_duties),
		["flow_check", "manifest_check", "seal_check"],
		"three duties complete"
	)
	a.equals(
		evidence.collected_ids(),
		["camera_2314", "command_access", "manifest_override", "seal_marks"],
		"exactly four clues collected"
	)
	a.equals(
		_sorted_copy(state.triggered_thresholds),
		["alarm_state", "lockdown_state"],
		"exactly two escalations"
	)

	var board := CaseBoardState.new()
	board.configure(chapter_data["board"])
	board.place_node("actor", "command_access")
	board.place_node("sequence", "time_2314")
	board.place_node("sequence", "command_access")
	board.place_node("motive", "manifest_override")

	var reports := ReportService.new()
	reports.configure(chapter_data["reports"])
	a.is_true(
		reports.submit("command_coverup", board, evidence).ok,
		"canonical report is evidence-backed"
	)

	var final_event := state.apply_interaction(InteractionResult.from_content(interactions[5]))
	a.equals(final_event["action_count"], 6, "report is the sixth meaningful action")
	a.is_true(state.flags.has("report_submitted"), "prototype reaches one conclusion state")
	a.is_true(state.is_prototype_complete(), "completion requires report at action six")


func _sorted_copy(values: Array) -> Array:
	var copied: Array = values.duplicate()
	copied.sort()
	return copied
