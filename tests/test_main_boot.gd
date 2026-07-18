extends RefCounted

const MainScript := preload("res://scripts/app/main.gd")


func run(a) -> void:
	_test_main_scene_boots(a)
	_test_cancel_re_enables_player_controls(a)


func _test_main_scene_boots(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for Main smoke")
	if tree == null:
		return

	var save_root := "user://saves_test_main_boot_%d" % Time.get_ticks_usec()
	var main = _boot_main_for_test(a, save_root)
	if main == null:
		return

	a.is_true(not main.content.is_empty(), "Main boot should load chapter content")
	a.equals(main.chapter.action_count, 0, "Fresh Main boot should start at action_count 0")
	a.is_true(main.get_node_or_null("CargoRoom") != null, "Main should include CargoRoom")
	a.is_true(main.get_node_or_null("HUD") != null, "Main should include HUD")
	a.is_true(main.get_node_or_null("DialoguePanel") != null, "Main should include DialoguePanel")
	a.is_true(main.get_node_or_null("CaseBoard") != null, "Main should include CaseBoard")
	a.is_true(main.get_node_or_null("ReportPanel") != null, "Main should include ReportPanel")
	a.is_true(
		FileAccess.file_exists("%s/chapter_start.json" % save_root),
		"Main boot should write chapter_start under injected save root"
	)

	_cleanup_main(main)


func _test_cancel_re_enables_player_controls(a) -> void:
	var save_root := "user://saves_test_main_cancel_controls_%d" % Time.get_ticks_usec()
	var main = _boot_main_for_test(a, save_root)
	if main == null:
		return

	a.is_true(main.player != null, "Main should resolve player for controls sync")
	a.is_true(main.dialogue != null, "Main should resolve dialogue for confirmation cancel")
	if main.player == null or main.dialogue == null:
		_cleanup_main(main)
		return

	if main.board_ui != null:
		main.board_ui.hide()
	if main.report_ui != null:
		main.report_ui.hide()

	main.dialogue.present_confirmation({
		"prompt": "Log the seal breach?",
		"confirmation": "Commit this action?",
	})
	main._sync_player_controls()
	a.equals(
		main.player.controls_enabled,
		false,
		"Awaiting confirmation should disable player controls"
	)
	a.equals(
		main.dialogue.awaiting_confirmation,
		true,
		"present_confirmation should set awaiting_confirmation"
	)

	# Capture awaiting flag at the moment cancelled fires (must already be cleared).
	var awaiting_at_emit: Array = []
	var on_cancelled := func() -> void:
		awaiting_at_emit.append(main.dialogue.awaiting_confirmation)
	main.dialogue.cancelled.connect(on_cancelled)

	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	main.dialogue._unhandled_input(cancel)

	a.equals(awaiting_at_emit.size(), 1, "Cancel input should emit cancelled once")
	a.equals(
		awaiting_at_emit[0] if not awaiting_at_emit.is_empty() else true,
		false,
		"cancelled should fire only after awaiting_confirmation is cleared"
	)
	a.equals(
		main.dialogue.awaiting_confirmation,
		false,
		"Cancel should clear awaiting_confirmation"
	)
	a.equals(
		main.player.controls_enabled,
		true,
		"Cancel should re-enable player controls when board/report are closed"
	)

	_cleanup_main(main)


func _boot_main_for_test(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for Main")
	if tree == null:
		return null

	var packed: PackedScene = load("res://scenes/main.tscn")
	a.is_true(packed != null, "scenes/main.tscn should load as PackedScene")
	if packed == null:
		return null

	var main = packed.instantiate()
	a.is_true(main != null, "Main scene should instantiate")
	if main == null:
		return null

	a.is_true(main is MainScript or main.get_script() == MainScript, "Main root should use main.gd")
	main.configure_for_test(save_root)
	tree.root.add_child(main)

	if main.content.is_empty():
		main.boot()

	return main


func _cleanup_main(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if main.saves != null and main.saves.has_method("clear_test_files"):
		main.saves.clear_test_files()
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
