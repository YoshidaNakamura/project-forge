extends RefCounted

const MainScript := preload("res://scripts/app/main.gd")


func run(a) -> void:
	_test_main_scene_boots(a)


func _test_main_scene_boots(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for Main smoke")
	if tree == null:
		return

	var packed: PackedScene = load("res://scenes/main.tscn")
	a.is_true(packed != null, "scenes/main.tscn should load as PackedScene")
	if packed == null:
		return

	var save_root := "user://saves_test_main_boot_%d" % Time.get_ticks_usec()
	var main = packed.instantiate()
	a.is_true(main != null, "Main scene should instantiate")
	if main == null:
		return

	a.is_true(main is MainScript or main.get_script() == MainScript, "Main root should use main.gd")
	main.configure_for_test(save_root)
	tree.root.add_child(main)

	if main.content.is_empty():
		main.boot()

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

	if main.saves != null and main.saves.has_method("clear_test_files"):
		main.saves.clear_test_files()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
