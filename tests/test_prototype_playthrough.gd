extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const ChapterState := preload("res://scripts/core/chapter_state.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const InteractionController := preload("res://scripts/interaction/interaction_controller.gd")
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
	state.configure(chapter_data["thresholds"], int(chapter_data["action_budget"]))
	var evidence := EvidenceRegistry.new()
	evidence.configure(chapter_data["clues"])
	var controller := InteractionController.new()
	controller.configure(chapter_data["interactions"])

	# The core plan, by id. The chapter now offers optional side-channels
	# between these, so position in the array stopped meaning order of play.
	var core_plan := [
		"log_seal", "reconcile_manifest", "question_mara",
		"inspect_camera", "recover_audit",
	]
	var interactions: Array = chapter_data["interactions"]
	for plan_id in core_plan:
		var authored: Dictionary = {}
		for item in interactions:
			if String((item as Dictionary).get("id", "")) == plan_id:
				authored = item
		a.is_true(
			controller.conditions_met(authored, state.flags),
			"interaction %s should meet conditions before apply" % plan_id
		)
		var event := state.apply_interaction(InteractionResult.from_content(authored))
		evidence.apply_committed_event(event)

	a.equals(state.action_count, 5, "five pre-report actions committed")
	a.equals(
		state.completed_duties,
		["seal_check", "manifest_check", "flow_check"],
		"three duties complete in plan order"
	)
	a.equals(
		evidence.collected_ids(),
		["camera_2314", "command_access", "manifest_override", "seal_marks"],
		"exactly four clues collected"
	)
	# The frugal run: five core actions fire only the alarm. The lockdown now
	# sits at action six, which a player who spends nothing extra meets on the
	# report itself - the bay seals as they file.
	a.equals(
		state.triggered_thresholds,
		["alarm_state"],
		"one escalation after the frugal core"
	)
	a.equals(
		state.applied_interactions,
		[
			"log_seal",
			"reconcile_manifest",
			"question_mara",
			"inspect_camera",
			"recover_audit",
		],
		"five actions applied in plan order"
	)
	a.is_true(state.flags.has("amber_alarm"), "alarm threshold sets amber_alarm")
	a.is_true(state.flags.has("mara_guarded"), "alarm threshold sets mara_guarded")
	a.is_true(state.flags.has("audit_recovered"), "audit_recovered before report step")

	var board := CaseBoardState.new()
	board.configure(chapter_data["board"])
	a.is_true(board.place_node("actor", "command_access"), "place actor:command_access")
	a.is_true(board.place_node("sequence", "time_2314"), "place sequence:time_2314")
	a.is_true(board.place_node("sequence", "command_access"), "place sequence:command_access")
	a.is_true(board.place_node("motive", "manifest_override"), "place motive:manifest_override")

	var reports := ReportService.new()
	reports.configure(chapter_data["reports"])
	a.is_true(
		reports.submit("command_coverup", board, evidence).ok,
		"canonical report is evidence-backed"
	)

	var report_authored: Dictionary = {}
	for item in interactions:
		if String((item as Dictionary).get("id", "")) == "submit_report":
			report_authored = item
	a.is_true(
		controller.conditions_met(report_authored, state.flags),
		"submit_report should meet conditions before apply"
	)
	var final_event := state.apply_interaction(InteractionResult.from_content(report_authored))
	a.equals(final_event["action_count"], 6, "report is the sixth meaningful action")
	a.equals(
		state.applied_interactions,
		[
			"log_seal",
			"reconcile_manifest",
			"question_mara",
			"inspect_camera",
			"recover_audit",
			"submit_report",
		],
		"six actions applied in plan order"
	)
	a.is_true(state.flags.has("report_submitted"), "prototype reaches one conclusion state")
	# The frugal run spends nothing extra, so the sixth spend is the report and
	# the lockdown fires as it is filed - the bay seals on the signature.
	a.is_true(state.flags.has("red_lockdown"), "the lockdown fires as the report is filed")
	a.is_true(state.flags.has("report_only"), "the lockdown sets report_only")
	a.is_true(state.is_prototype_complete(), "the filed report completes the chapter")
