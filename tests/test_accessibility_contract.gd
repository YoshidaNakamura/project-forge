extends RefCounted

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
