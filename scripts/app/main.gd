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

var chapter = ChapterState.new()
var evidence = EvidenceRegistry.new()
var board = CaseBoardState.new()
var report = ReportService.new()
var saves = CheckpointService.new()
var content: Dictionary = {}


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
	var start: Dictionary = make_snapshot()
	var start_save: Dictionary = saves.save_chapter_start(start)
	if not start_save.get("ok", false):
		push_error("chapter_start save failed: %s" % str(start_save.get("error", "unknown")))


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


func _resolve_children() -> void:
	if presentation == null:
		presentation = get_node_or_null("PresentationEvents")
	if interaction == null:
		interaction = get_node_or_null("InteractionController")


func make_snapshot() -> Dictionary:
	return {
		"schema_version": CheckpointService.SCHEMA_VERSION,
		"chapter_id": content.get("id", "cargo_seal_breach"),
		"chapter": chapter.snapshot(),
		"evidence": evidence.snapshot(),
		"board": board.snapshot(),
		"report": report.snapshot(),
	}
