extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const MainScript := preload("res://scripts/app/main.gd")
const PresentationEventsScript := preload("res://scripts/presentation/presentation_events.gd")
const InteractionControllerScript := preload("res://scripts/interaction/interaction_controller.gd")


func run(a) -> void:
	_test_commit_pipeline(a)
	_test_post_commit_dialogue_helper(a)
	_test_submit_report_requires_audit_recovered(a)
	_test_report_ready_requires_audit_recovered(a)


func _test_commit_pipeline(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for Main")
	if tree == null:
		return

	var save_root := "user://saves_test_main_commit_%d" % Time.get_ticks_usec()
	var main = MainScript.new()
	main.name = "MainCommitTest"

	var presentation = PresentationEventsScript.new()
	presentation.name = "PresentationEvents"
	var interaction = InteractionControllerScript.new()
	interaction.name = "InteractionController"
	main.add_child(presentation)
	main.add_child(interaction)
	main.presentation = presentation
	main.interaction = interaction
	main.configure_for_test(save_root)

	var published: Array = []
	var clues: Array = []
	presentation.committed.connect(
		func(event: Dictionary) -> void:
			published.append(event.duplicate(true))
	)
	presentation.clue_acquired.connect(
		func(clue_id: String) -> void:
			clues.append(clue_id)
	)

	tree.root.add_child(main)
	# SceneTree._initialize may not deliver Node._ready synchronously; boot explicitly.
	if main.content.is_empty():
		main.boot()

	a.equals(main.chapter.action_count, 0, "Main boot should leave action_count at 0")
	a.is_true(
		FileAccess.file_exists("%s/chapter_start.json" % save_root),
		"Main boot should save chapter_start under injected save root"
	)

	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.equals(loaded.get("ok"), true, "Chapter content should load for commit test")
	if not loaded.get("ok", false):
		_cleanup(tree, main, save_root)
		return

	var log_seal_content: Dictionary = {}
	for interaction_data in loaded["value"]["interactions"]:
		if interaction_data["id"] == "log_seal":
			log_seal_content = interaction_data
			break
	a.is_true(not log_seal_content.is_empty(), "log_seal interaction should exist in content")

	var result = InteractionResult.from_content(log_seal_content)
	var event: Dictionary = main.commit_interaction(result)

	a.equals(event.get("error"), "", "commit_interaction should succeed for log_seal")
	a.equals(main.chapter.action_count, 1, "Committing log_seal should advance action_count to 1")
	a.equals(
		main.evidence.collected_ids(),
		["seal_marks"],
		"Evidence should collect seal_marks after commit"
	)
	a.equals(published.size(), 1, "Presentation should publish exactly one committed event")
	a.equals(clues, ["seal_marks"], "Presentation should emit clue_acquired for seal_marks")
	a.is_true(
		FileAccess.file_exists("%s/checkpoint.json" % save_root),
		"commit_interaction should write checkpoint.json under injected save root"
	)

	var snap: Dictionary = main.make_snapshot()
	a.equals(snap.get("schema_version"), CheckpointService.SCHEMA_VERSION, "snapshot schema")
	a.equals(snap.get("chapter_id"), "cargo_seal_breach", "snapshot chapter_id")
	a.equals(snap.get("chapter", {}).get("action_count"), 1, "snapshot chapter action_count")
	a.has_key(snap, "evidence", "snapshot should include evidence")
	a.has_key(snap, "board", "snapshot should include board")
	a.has_key(snap, "report", "snapshot should include report")

	_cleanup(tree, main, save_root)


func _test_post_commit_dialogue_helper(a) -> void:
	var main = MainScript.new()
	a.is_true(
		main.has_method("_post_commit_dialogue"),
		"Main should expose _post_commit_dialogue for threshold vs SHIFT LOG"
	)
	if not main.has_method("_post_commit_dialogue"):
		main.free()
		return

	# An action that fires a threshold must still report what the player did. The
	# NPC's reaction is queued behind it rather than replacing it - dropping the
	# text here silently cost the game two chapter-linking beats.
	var with_threshold: Dictionary = main._post_commit_dialogue(
		{"threshold_id": "alarm_state", "text": "Seal logged."}
	)
	a.equals(
		with_threshold,
		{"speaker": "SHIFT LOG", "body": "Seal logged."},
		"Threshold commit must still surface the action's own text"
	)
	a.is_true(
		main.has_method("_queue_dialogue") and main.has_method("_present_next_queued"),
		"Main should queue presentations rather than overwrite them"
	)
	main._dialogue_queue.clear()
	main._queue_dialogue("MARA", "They heard you ask.")
	a.equals(main._dialogue_queue.size(), 1, "A queued line should wait its turn")
	main._queue_dialogue("MARA", "")
	a.equals(main._dialogue_queue.size(), 1, "An empty line should not be queued")
	main._dialogue_queue.clear()

	var without_threshold: Dictionary = main._post_commit_dialogue(
		{"threshold_id": "", "text": "Seal logged."}
	)
	a.equals(
		without_threshold,
		{"speaker": "SHIFT LOG", "body": "Seal logged."},
		"Non-threshold commit should present SHIFT LOG body"
	)

	var missing_key: Dictionary = main._post_commit_dialogue({"text": "Done."})
	a.equals(
		missing_key,
		{"speaker": "SHIFT LOG", "body": "Done."},
		"Missing threshold_id should present SHIFT LOG"
	)
	main.free()


func _test_submit_report_requires_audit_recovered(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for submit_report gate")
	if tree == null:
		return

	var save_root := "user://saves_test_main_submit_%d" % Time.get_ticks_usec()
	var main = MainScript.new()
	main.name = "MainSubmitGateTest"

	var presentation = PresentationEventsScript.new()
	presentation.name = "PresentationEvents"
	var interaction = InteractionControllerScript.new()
	interaction.name = "InteractionController"
	main.add_child(presentation)
	main.add_child(interaction)
	main.presentation = presentation
	main.interaction = interaction
	main.configure_for_test(save_root)

	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()

	# Board/evidence valid for mara_sabotage (ReportService.can_submit can pass after Action 4),
	# but chapter flags lack audit_recovered — Main must still block.
	main.board.place_node("actor", "mara")
	main.board.place_node("actor", "manifest_override")
	main.board.place_node("sequence", "seal_marks")
	main.board.place_node("sequence", "time_2314")
	main.board.place_node("motive", "manifest_override")
	main.evidence.apply_committed_event({
		"action_count": 4,
		"grant_clues": ["seal_marks", "manifest_override", "camera_2314"],
	})

	var eligibility: Dictionary = main.report.can_submit("mara_sabotage", main.board, main.evidence)
	a.equals(eligibility.get("ok"), true, "Board setup should be ReportService-eligible for mara_sabotage")

	var blocked: Dictionary = main.submit_report("mara_sabotage")
	a.equals(blocked.get("ok"), false, "submit_report without audit_recovered must fail")
	a.equals(
		blocked.get("error"),
		"Report blocked",
		"Blocked submit should return Report blocked error"
	)
	a.equals(main.chapter.action_count, 0, "Blocked submit must not advance action_count")
	a.equals(
		main.report.snapshot().get("submitted_hypothesis"),
		"",
		"Blocked submit must not lock ReportService"
	)
	a.is_true(
		not main.chapter.flags.has("report_submitted"),
		"Blocked submit must not set report_submitted"
	)

	main.chapter.flags["audit_recovered"] = true
	var allowed: Dictionary = main.submit_report("mara_sabotage")
	a.equals(allowed.get("ok"), true, "submit_report with audit_recovered should succeed")
	a.equals(main.chapter.action_count, 1, "Allowed submit should advance action_count")
	a.is_true(
		main.chapter.flags.has("report_submitted"),
		"Allowed submit should set report_submitted"
	)

	var double: Dictionary = main.submit_report("mara_sabotage")
	a.equals(double.get("ok"), false, "Second submit_report must be blocked")
	a.equals(
		double.get("error"),
		"Report blocked",
		"Double submit should fail via forbids report_submitted"
	)
	a.equals(main.chapter.action_count, 1, "Double submit must not advance time again")

	_cleanup(tree, main, save_root)


func _test_report_ready_requires_audit_recovered(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for report_ready gate")
	if tree == null:
		return

	var save_root := "user://saves_test_main_report_ready_%d" % Time.get_ticks_usec()
	var main = MainScript.new()
	main.name = "MainReportReadyGateTest"

	var presentation = PresentationEventsScript.new()
	presentation.name = "PresentationEvents"
	var interaction = InteractionControllerScript.new()
	interaction.name = "InteractionController"
	main.add_child(presentation)
	main.add_child(interaction)
	main.presentation = presentation
	main.interaction = interaction
	main.configure_for_test(save_root)

	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()

	# Same board eligibility as mara_sabotage after early actions — can_submit alone must not
	# fire report_ready before audit_recovered (submit_report conditions).
	main.board.place_node("actor", "mara")
	main.board.place_node("actor", "manifest_override")
	main.board.place_node("sequence", "seal_marks")
	main.board.place_node("sequence", "time_2314")
	main.board.place_node("motive", "manifest_override")
	main.evidence.apply_committed_event({
		"action_count": 4,
		"grant_clues": ["seal_marks", "manifest_override", "camera_2314"],
	})

	var eligibility: Dictionary = main.report.can_submit("mara_sabotage", main.board, main.evidence)
	a.equals(eligibility.get("ok"), true, "Board setup should be ReportService-eligible for mara_sabotage")

	a.is_true(
		main.has_method("should_emit_report_ready"),
		"Main should expose should_emit_report_ready helper"
	)
	if not main.has_method("should_emit_report_ready"):
		_cleanup(tree, main, save_root)
		return

	a.equals(
		main.should_emit_report_ready(),
		false,
		"should_emit_report_ready without audit_recovered must be false"
	)

	var ready_count: Array = []
	presentation.report_ready.connect(func() -> void: ready_count.append(true))

	# Minimal report_ui stub so _open_report can show without scene tree widgets.
	var report_ui := Control.new()
	report_ui.name = "ReportPanel"
	report_ui.hide()
	main.add_child(report_ui)
	main.report_ui = report_ui

	main._open_report()
	a.equals(ready_count.size(), 0, "Opening report without audit_recovered must not emit report_ready")
	a.equals(report_ui.visible, true, "_open_report should still show the report panel")

	report_ui.hide()
	main.chapter.flags["audit_recovered"] = true
	a.equals(
		main.should_emit_report_ready(),
		true,
		"should_emit_report_ready with audit_recovered and eligible hypothesis should be true"
	)

	main._open_report()
	a.equals(ready_count.size(), 1, "Opening report with audit_recovered should emit report_ready once")
	# Backed out and opened again: the chime and its caption said it already
	# (once a chapter, sfx_levels.json); they repeated on every open (QA, 21/10).
	report_ui.hide()
	main._open_report()
	report_ui.hide()
	main._open_report()
	a.equals(ready_count.size(), 1, "Reopening the report does not sound the board-ready cue again")

	main.chapter.flags["report_submitted"] = true
	a.equals(
		main.should_emit_report_ready(),
		false,
		"should_emit_report_ready after report_submitted must be false"
	)

	_cleanup(tree, main, save_root)


func _cleanup(tree: SceneTree, main: Node, save_root: String) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
	# Extra safety if clear missed anything under the unique root.
	for file_name in ["checkpoint.json", "checkpoint.backup.json", "chapter_start.json"]:
		var path := "%s/%s" % [save_root, file_name]
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
