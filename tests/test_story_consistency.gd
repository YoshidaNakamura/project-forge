extends RefCounted

## Three small ones round 3 found (R3-06 part B, item 6). A shift's closing
## card points at "the board over the lock" only in a room that has a board
## to read (only the holding row has one, ROW BOARD). A briefing voice that
## comes back under a new title says why. And an ending any record can reach
## does not quote "your own words" - the scapegoat's did, after a filing
## that said otherwise.

const Story := preload("res://tests/story_lookup.gd")
const ENDINGS := "res://content/endings.json"


func run(a) -> void:
	var titles := {}
	for path in Story.chapter_paths():
		var chapter := Story.load_json(path)
		var body := String((chapter.get("chapter_end", {}) as Dictionary).get("body", ""))
		if body.contains("over the lock"):
			var has_board := false
			for entry in chapter.get("interactions", []):
				var target := String((entry as Dictionary).get("target", ""))
				has_board = has_board or (target.contains("board") and target != "report_panel")
			a.is_true(has_board, "%s: the closing card reads a board over the lock the room does not have" % path)
		var briefing: Dictionary = chapter.get("briefing", {})
		var who := String(briefing.get("speaker", "")).get_slice(",", 0).strip_edges()
		var person := who.get_slice(" ", who.get_slice_count(" ") - 1)
		var title := who.trim_suffix(person).strip_edges()
		if titles.has(person) and titles[person] != title:
			var text := String(briefing.get("text", ""))
			a.is_true(text.contains(person) and text.contains("moved"),
				"%s: %s was '%s' and is now '%s' - the briefing says so" % [path, person, titles[person], title])
		titles[person] = title
	var endings := Story.load_json(ENDINGS)
	var mapping: Dictionary = endings.get("mapping", {})
	for choice in endings.get("choices", []):
		if bool((choice as Dictionary).get("requires_all_canonical", false)):
			continue
		var ending_id := String(mapping.get(String((choice as Dictionary).get("id", "")), ""))
		var ending: Dictionary = (endings.get("endings", {}) as Dictionary).get(ending_id, {})
		for card in ending.get("cards", []):
			a.is_true(not String(card).to_lower().contains("your own words"),
				"ending %s, open to any record, quotes 'your own words': '%s'" % [ending_id, card])
