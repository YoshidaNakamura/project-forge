extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const CheckpointService := preload("res://scripts/save/checkpoint_service.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const MainScript := preload("res://scripts/app/main.gd")
const PresentationEventsScript := preload("res://scripts/presentation/presentation_events.gd")
const InteractionControllerScript := preload("res://scripts/interaction/interaction_controller.gd")


func run(a) -> void:
	_test_commit_pipeline(a)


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


func _cleanup(tree: SceneTree, main: Node, save_root: String) -> void:
	if main.saves != null and main.saves.has_method("clear_test_files"):
		main.saves.clear_test_files()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
	# Extra safety if clear missed anything under the unique root.
	for file_name in ["checkpoint.json", "checkpoint.backup.json", "chapter_start.json"]:
		var path := "%s/%s" % [save_root, file_name]
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
