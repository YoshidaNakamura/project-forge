extends RefCounted

const ContentLoader := preload("res://scripts/content/content_loader.gd")


func run(a) -> void:
	var result: Dictionary = ContentLoader.load_chapter("res://content/chapter_1.json")
	a.is_true(result.get("ok", false), "Chapter 1 content should load: %s" % result)
	if not result.get("ok", false):
		return

	var chapter: Dictionary = result["value"]
	a.equals(chapter["id"], "cargo_seal_breach", "Chapter ID should match")
	a.equals(chapter["duties"].size(), 3, "Chapter should have exactly three duties")
	a.equals(chapter["clues"].size(), 4, "Chapter should have exactly four clues")
	a.equals(chapter["interactions"].size(), 6, "Chapter should have exactly six interactions")

	var threshold_actions: Array = []
	for threshold in chapter["thresholds"]:
		threshold_actions.append(int(threshold["at_action"]))
	a.equals(threshold_actions, [3, 5], "Threshold actions should be 3 and 5")

	a.equals(chapter["board"]["nodes"].size(), 6, "Board should have exactly six nodes")
	a.equals(chapter["reports"].size(), 2, "Chapter should have exactly two reports")
	a.equals(chapter["interactions"][5]["kind"], "report", "Sixth interaction should be a report")

	for required_key in ContentLoader.REQUIRED_KEYS:
		var missing_key_chapter: Dictionary = chapter.duplicate(true)
		missing_key_chapter.erase(required_key)
		var missing_key_path := "user://chapter_missing_%s.json" % required_key
		_write_json(missing_key_path, missing_key_chapter)
		var missing_key_result: Dictionary = ContentLoader.load_chapter(missing_key_path)
		a.is_true(not missing_key_result.get("ok", false), "Missing %s should be rejected" % required_key)
		a.is_true(
			required_key in missing_key_result.get("error", ""),
			"Missing-key error should identify %s" % required_key
		)

	var duplicate_interaction_chapter: Dictionary = chapter.duplicate(true)
	duplicate_interaction_chapter["interactions"][5]["id"] = duplicate_interaction_chapter["interactions"][0]["id"]
	var duplicate_path := "user://chapter_duplicate_interaction.json"
	_write_json(duplicate_path, duplicate_interaction_chapter)
	var duplicate_result: Dictionary = ContentLoader.load_chapter(duplicate_path)
	a.is_true(not duplicate_result.get("ok", false), "Duplicate interaction IDs should be rejected")
	a.is_true(
		"Duplicate interaction id" in duplicate_result.get("error", ""),
		"Duplicate interaction error should explain the rejection"
	)


func _write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
