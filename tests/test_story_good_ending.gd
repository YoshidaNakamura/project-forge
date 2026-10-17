extends RefCounted

## The good ending hands the log to someone the player has met (R3-06 part
## B, item 1). It used to credit "the surveillance technician" and "the
## surveillance deck", neither of which the game ever shows; shift three
## establishes that the store Command cannot erase is Ester Holm's archive
## (holm_trail, ask_holm_trail).

const Story := preload("res://tests/story_lookup.gd")
const ENDINGS := "res://content/endings.json"


func run(a) -> void:
	for path in Story.json_files("res://content"):
		var text := FileAccess.get_file_as_string(path).to_lower()
		for ghost in ["surveillance technician", "surveillance deck"]:
			a.is_true(not text.contains(ghost), "%s: nobody in the game is the '%s'" % [path, ghost])
	var endings := Story.load_json(ENDINGS)
	var detail := ""
	for choice in endings.get("choices", []):
		if String((choice as Dictionary).get("id", "")) == "redirect":
			detail = String((choice as Dictionary).get("detail", ""))
	a.is_true(detail.contains("Holm"), "the good door names whose archive it is: '%s'" % detail)
	var cards: Array = ((endings.get("endings", {}) as Dictionary).get("redirect", {}) as Dictionary).get("cards", [])
	a.is_true(not cards.is_empty() and String(cards[0]).contains("Holm"),
		"the good ending's first card is Holm taking the log")
