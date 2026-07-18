extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const InteractionControllerScript := preload("res://scripts/interaction/interaction_controller.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")


func run(a) -> void:
	_test_seal_confirm_cancel_and_gating(a)
	_test_free_text_path(a)


func _test_seal_confirm_cancel_and_gating(a) -> void:
	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.equals(loaded.get("ok"), true, "Chapter content should load for interaction tests")
	if not loaded.get("ok", false):
		return

	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree")
	if tree == null:
		return

	var controller = InteractionControllerScript.new()
	tree.root.add_child(controller)

	var confirmations: Array = []
	var free_texts: Array = []
	controller.confirmation_requested.connect(
		func(interaction: Dictionary) -> void:
			confirmations.append(interaction.duplicate(true))
	)
	controller.free_text_requested.connect(
		func(text: String) -> void:
			free_texts.append(text)
	)

	controller.configure(loaded["value"]["interactions"])

	var requested: bool = controller.request_target("seal_c17", {})
	a.equals(requested, true, "seal_c17 with empty flags should find log_seal")
	a.equals(confirmations.size(), 1, "seal_c17 should emit confirmation_requested")
	a.equals(confirmations[0].get("id"), "log_seal", "Pending confirmation should be log_seal")
	a.equals(free_texts.size(), 0, "Time-advancing seal should not emit free_text")

	var result = controller.confirm()
	a.is_true(result != null, "confirm() should return InteractionResult")
	a.is_true(result is InteractionResult, "confirm() should return InteractionResult type")
	a.equals(result.interaction_id, "log_seal", "Confirmed result should be log_seal")
	a.equals(result.advances_time, true, "log_seal should advance time")
	a.equals(result.set_flags, ["seal_logged"], "log_seal set_flags should map from content set")

	controller.request_target("seal_c17", {})
	controller.cancel()
	var cancelled = controller.confirm()
	a.is_true(cancelled == null, "confirm() after cancel should return null")

	confirmations.clear()

	var forbidden: bool = controller.request_target("seal_c17", {"seal_logged": true})
	a.equals(forbidden, false, "seal_c17 should be forbidden after seal_logged")
	a.equals(confirmations.size(), 0, "Forbidden seal request should emit no confirmation")

	var unlocked: bool = controller.request_target("cargo_terminal", {"seal_logged": true})
	a.equals(unlocked, true, "cargo_terminal should unlock reconcile_manifest after seal_logged")
	a.equals(confirmations.size(), 1, "cargo_terminal should emit reconcile confirmation")
	a.equals(
		confirmations[0].get("id"),
		"reconcile_manifest",
		"Unlocked terminal confirmation should be reconcile_manifest"
	)

	tree.root.remove_child(controller)
	controller.free()


func _test_free_text_path(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for free-text")
	if tree == null:
		return

	var controller = InteractionControllerScript.new()
	tree.root.add_child(controller)

	var confirmations: Array = []
	var free_texts: Array = []
	controller.confirmation_requested.connect(
		func(interaction: Dictionary) -> void:
			confirmations.append(interaction)
	)
	controller.free_text_requested.connect(
		func(text: String) -> void:
			free_texts.append(text)
	)

	controller.configure(
		[
			{
				"id": "read_plaque",
				"kind": "object",
				"target": "plaque",
				"requires": [],
				"forbids": [],
				"set": [],
				"complete_duties": [],
				"grant_clues": [],
				"advances_time": false,
				"confirmation": "",
				"prompt": "Read the plaque?",
				"text": "A faded bay plaque.",
			}
		]
	)

	var requested: bool = controller.request_target("plaque", {})
	a.equals(requested, true, "Non-advancing plaque should be requestable")
	a.equals(confirmations.size(), 0, "Free-text path should not request confirmation")
	a.equals(free_texts, ["A faded bay plaque."], "Free-text path should emit interaction text")
	a.is_true(controller.confirm() == null, "Free-text path should leave no pending confirm")

	tree.root.remove_child(controller)
	controller.free()
