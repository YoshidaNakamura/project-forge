extends RefCounted

const MainScript := preload("res://scripts/app/main.gd")


func run(a) -> void:
	for action in ["move_up", "move_down", "move_left", "move_right", "interact", "open_board"]:
		a.is_true(InputMap.has_action(action), "input action exists: %s" % action)

	var captions: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://content/copy/accessibility_captions.json")
	)
	a.is_true(captions is Dictionary, "accessibility captions file should parse")
	if not captions is Dictionary:
		return

	a.equals(captions.keys().size(), 7, "every gameplay audio class has a caption")
	for key in [
		"cargo_ambience",
		"time_advance",
		"clue_acquired",
		"board_ready",
		"warning",
		"alarm_state",
		"lockdown_state",
	]:
		a.is_true(captions.has(key), "caption exists: %s" % key)

	var loaded: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	var chapter: Dictionary = loaded.value
	for clue in chapter.clues:
		a.is_true(String(clue.body).length() > 20, "clue has text, not color-only: %s" % clue.id)

	_test_cue_caption_policy(a)
	_test_boot_requests_ambience_caption(a)


func _test_cue_caption_policy(a) -> void:
	var main := MainScript.new()
	a.equals(
		main.cue_caption_key_for_committed({"threshold_id": ""}),
		"time_advance",
		"non-threshold commit should caption time_advance"
	)
	a.equals(
		main.cue_caption_key_for_committed({"action_count": 1}),
		"time_advance",
		"missing threshold_id should caption time_advance"
	)
	a.equals(
		main.cue_caption_key_for_committed({"threshold_id": "alarm_state"}),
		"",
		"threshold commit should suppress time_advance caption"
	)
	a.equals(
		main.cue_caption_key_for_clue_acquired(false),
		"clue_acquired",
		"non-threshold clue should caption clue_acquired"
	)
	a.equals(
		main.cue_caption_key_for_clue_acquired(true),
		"",
		"threshold clue should suppress clue_acquired caption"
	)
	main.free()


func _test_boot_requests_ambience_caption(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "SceneTree required for ambience caption boot smoke")
	if tree == null:
		return

	var save_root := "user://saves_test_ambience_caption_%d" % Time.get_ticks_usec()
	var packed: PackedScene = load("res://scenes/main.tscn")
	a.is_true(packed != null, "main.tscn should load")
	if packed == null:
		return

	var main = packed.instantiate()
	a.is_true(main != null, "Main should instantiate")
	if main == null:
		return

	var stub_hud := _CaptionStubHud.new()
	main.hud = stub_hud
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()

	a.is_true(
		stub_hud.captions.has(String(main.captions.get("cargo_ambience", ""))),
		"boot should request cargo_ambience caption once"
	)

	if main.saves != null and main.saves.has_method("clear_test_files"):
		main.saves.clear_test_files()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


class _CaptionStubHud:
	extends RefCounted
	var captions: Array[String] = []

	func show_caption(text: String) -> void:
		captions.append(text)
