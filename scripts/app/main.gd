extends Node

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const ChapterState := preload("res://scripts/core/chapter_state.gd")
const EvidenceRegistry := preload("res://scripts/evidence/evidence_registry.gd")
const CaseBoardState := preload("res://scripts/board/case_board_state.gd")
const ReportService := preload("res://scripts/report/report_service.gd")
const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")

var presentation
var interaction
var player
var hud
var dialogue
var board_ui
var report_ui
var recovery_notice

var chapter = ChapterState.new()
var evidence = EvidenceRegistry.new()
var board = CaseBoardState.new()
var report = ReportService.new()
var saves = CheckpointService.new()
var content: Dictionary = {}

var _signals_wired := false


func configure_for_test(save_root: String) -> void:
	saves = CheckpointService.new(save_root)


func _ready() -> void:
	boot()


func boot() -> void:
	_resolve_children()
	if presentation == null or interaction == null:
		push_error("Main boot requires PresentationEvents and InteractionController")
		return

	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	if not loaded.get("ok", false):
		push_error(String(loaded.get("error", "chapter load failed")))
		return

	content = loaded["value"]
	chapter.configure(content["thresholds"])
	evidence.configure(content["clues"])
	board.configure(content["board"])
	report.configure(content["reports"])
	interaction.configure(content["interactions"])

	if board_ui != null and board_ui.has_method("configure"):
		board_ui.configure(board, content["board"], evidence, content["clues"])

	_wire_signals()

	if board_ui != null:
		board_ui.hide()
	if report_ui != null:
		report_ui.hide()
	if recovery_notice != null:
		recovery_notice.hide()

	var recovered: Dictionary = saves.load_with_recovery()
	if recovered.get("ok", false):
		_restore_snapshot(recovered.get("snapshot", {}))
		_refresh_hud_from_state()
		if String(recovered.get("source", "")) != "current" and recovery_notice != null:
			recovery_notice.show()
	else:
		var start_save: Dictionary = saves.save_chapter_start(make_snapshot())
		if not start_save.get("ok", false):
			push_error("chapter_start save failed: %s" % str(start_save.get("error", "unknown")))

	if dialogue != null and dialogue.has_method("present"):
		var briefing: Dictionary = content.get("briefing", {})
		dialogue.present(
			String(briefing.get("speaker", "")),
			"%s\n\n%s" % [String(briefing.get("text", "")), String(briefing.get("time_rule", ""))]
		)


func _wire_signals() -> void:
	if _signals_wired:
		return
	_signals_wired = true

	if player != null and player.has_signal("interaction_requested"):
		player.interaction_requested.connect(_on_interaction_requested)

	interaction.confirmation_requested.connect(_on_confirmation_requested)
	interaction.free_text_requested.connect(_on_free_text_requested)

	if dialogue != null:
		if dialogue.has_signal("confirmed"):
			dialogue.confirmed.connect(_on_interaction_confirmed)
		if dialogue.has_signal("cancelled"):
			dialogue.cancelled.connect(interaction.cancel)

	if board_ui != null and board_ui.has_signal("report_requested"):
		board_ui.report_requested.connect(_open_report)

	if report_ui != null and report_ui.has_signal("submit_requested"):
		report_ui.submit_requested.connect(_on_report_requested)

	presentation.committed.connect(_on_committed)
	presentation.threshold_changed.connect(_on_threshold_changed)
	presentation.caption_requested.connect(_on_caption_requested)


func _unhandled_input(event: InputEvent) -> void:
	if board_ui == null:
		return
	if event.is_action_pressed("open_board"):
		board_ui.visible = not board_ui.visible
		get_viewport().set_input_as_handled()


func _on_interaction_requested(target_id: String) -> void:
	interaction.request_target(target_id, chapter.flags)


func _on_confirmation_requested(interaction_data: Dictionary) -> void:
	if dialogue != null and dialogue.has_method("present_confirmation"):
		dialogue.present_confirmation(interaction_data)


func _on_free_text_requested(text: String) -> void:
	if dialogue != null and dialogue.has_method("present"):
		dialogue.present("SHIFT LOG", text)


func _on_interaction_confirmed() -> void:
	var result = interaction.confirm()
	if result == null:
		return
	var event: Dictionary = commit_interaction(result)
	if String(event.get("error", "")).is_empty() and dialogue != null and dialogue.has_method("present"):
		dialogue.present("SHIFT LOG", String(event.get("text", "")))


func _on_committed(event: Dictionary) -> void:
	if hud != null and hud.has_method("show_committed"):
		hud.show_committed(event)


func _on_caption_requested(text: String) -> void:
	if hud != null and hud.has_method("show_caption"):
		hud.show_caption(text)


func _on_threshold_changed(threshold_id: String) -> void:
	if hud != null and hud.has_method("show_threshold"):
		hud.show_threshold(threshold_id)
	for threshold in content.get("thresholds", []):
		if typeof(threshold) != TYPE_DICTIONARY:
			continue
		if String(threshold.get("id", "")) != threshold_id:
			continue
		presentation.caption_requested.emit(String(threshold.get("caption", "")))
		if dialogue != null and dialogue.has_method("present"):
			dialogue.present("MARA", String(threshold.get("npc_line", "")))
		return


func _open_report() -> void:
	if report_ui == null:
		return
	if report_ui.has_method("show_review_warning"):
		report_ui.show_review_warning(evidence.unreviewed_ids())
	if (
		report.can_submit("command_coverup", board, evidence).get("ok", false)
		or report.can_submit("mara_sabotage", board, evidence).get("ok", false)
	):
		presentation.report_ready.emit()
	report_ui.show()
	if board_ui != null:
		board_ui.hide()


func _on_report_requested(hypothesis_id: String) -> void:
	var result: Dictionary = submit_report(hypothesis_id)
	if not result.get("ok", false):
		if dialogue != null and dialogue.has_method("present"):
			dialogue.present("REPORT BLOCKED", String(result.get("error", "Board evidence is incomplete.")))
		return
	if report_ui != null:
		report_ui.hide()
	var conclusion: Dictionary = result.get("conclusion_copy", {})
	if dialogue != null and dialogue.has_method("present"):
		dialogue.present(
			String(conclusion.get("title", "")),
			"%s\n\n%s\n\n%s"
			% [
				String(conclusion.get("body", "")),
				String(conclusion.get("command_line", "")),
				String(conclusion.get("mara_line", "")),
			]
		)


func commit_interaction(result: InteractionResult) -> Dictionary:
	_resolve_children()
	if presentation == null:
		push_error("Main commit_interaction requires PresentationEvents")
		return {"error": "presentation missing"}
	var event: Dictionary = chapter.apply_interaction(result)
	if not String(event.get("error", "")).is_empty():
		return event
	evidence.apply_committed_event(event)
	presentation.publish(event)
	var save_result: Dictionary = saves.save_stable(make_snapshot())
	if not save_result.get("ok", false):
		push_error("checkpoint failed: %s" % str(save_result.get("error", "unknown")))
	return event


func submit_report(hypothesis_id: String) -> Dictionary:
	var warning_ids: Array[String] = evidence.unreviewed_ids()
	var result: Dictionary = report.submit(hypothesis_id, board, evidence)
	if not result.get("ok", false):
		return result
	var report_content: Dictionary = _find_interaction("submit_report")
	if report_content.is_empty():
		return {"ok": false, "error": "submit_report interaction missing"}
	var report_action = InteractionResult.from_content(report_content)
	var event: Dictionary = commit_interaction(report_action)
	return {
		"ok": String(event.get("error", "")).is_empty(),
		"player_feedback": result.get("player_feedback", ""),
		"unreviewed_warning": warning_ids,
		"conclusion_copy": content.get("conclusion_copy", {}),
	}


func make_snapshot() -> Dictionary:
	return {
		"schema_version": CheckpointService.SCHEMA_VERSION,
		"chapter_id": content.get("id", "cargo_seal_breach"),
		"chapter": chapter.snapshot(),
		"evidence": evidence.snapshot(),
		"board": board.snapshot(),
		"report": report.snapshot(),
	}


func _restore_snapshot(snapshot: Dictionary) -> void:
	chapter.restore(snapshot.get("chapter", {}))
	evidence.restore(snapshot.get("evidence", {}))
	board.restore(snapshot.get("board", {}))
	report.restore(snapshot.get("report", {}))


func _refresh_hud_from_state() -> void:
	if hud == null:
		return
	if hud.has_method("show_committed"):
		hud.show_committed({"action_count": chapter.action_count})
	if chapter.triggered_thresholds.is_empty():
		return
	var latest := String(chapter.triggered_thresholds[chapter.triggered_thresholds.size() - 1])
	if hud.has_method("show_threshold"):
		hud.show_threshold(latest)


func _find_interaction(interaction_id: String) -> Dictionary:
	for item in content.get("interactions", []):
		if typeof(item) == TYPE_DICTIONARY and String(item.get("id", "")) == interaction_id:
			return item
	return {}


func _resolve_children() -> void:
	if presentation == null:
		presentation = get_node_or_null("PresentationEvents")
	if interaction == null:
		interaction = get_node_or_null("InteractionController")
	if player == null:
		player = get_node_or_null("CargoRoom/Player")
	if hud == null:
		hud = get_node_or_null("HUD")
	if dialogue == null:
		dialogue = get_node_or_null("DialoguePanel")
	if board_ui == null:
		board_ui = get_node_or_null("CaseBoard")
	if report_ui == null:
		report_ui = get_node_or_null("ReportPanel")
	if recovery_notice == null:
		recovery_notice = get_node_or_null("RecoveryNotice")
