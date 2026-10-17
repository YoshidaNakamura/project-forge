extends RefCounted

## What any record can reach says nothing a wrong filing would make false
## (R4 story pass, P4; L5). Each shift's filed-report copy and closing card
## follow whichever conclusion was filed, and three of the four endings are
## open to any record - yet the ruin ending told every player "You were
## right about what it was for", the plain submission called the log
## "accurate", and shift three's copy renewed MV-11 "under the standard you
## named" whatever was named. These words claim a filing was right; they
## belong only where the record is known to be right.

const Story := preload("res://tests/story_lookup.gd")
const ENDINGS := "res://content/endings.json"
const CLAIMS := ["you were right", "accurate", "you named", "your own words", "the finding you filed"]


func run(a) -> void:
	var reachable: Array = []
	for path in Story.chapter_paths():
		var chapter := Story.load_json(path)
		var copy: Dictionary = chapter.get("conclusion_copy", {})
		for key in copy:
			reachable.append(["%s conclusion_copy.%s" % [path, key], String(copy[key])])
		var closing: Dictionary = chapter.get("chapter_end", {})
		for key in closing:
			reachable.append(["%s chapter_end.%s" % [path, key], String(closing[key])])
	var endings := Story.load_json(ENDINGS)
	var mapping: Dictionary = endings.get("mapping", {})
	var authored: Dictionary = endings.get("endings", {})
	var open := 0
	for entry in endings.get("choices", []):
		var choice: Dictionary = entry
		if bool(choice.get("requires_all_canonical", false)):
			continue
		open += 1
		var id := String(choice.get("id", ""))
		for key in ["label", "consequence", "detail"]:
			reachable.append(["choice %s.%s" % [id, key], String(choice.get(key, ""))])
		var ending: Dictionary = authored.get(String(mapping.get(id, "")), {})
		var cards: Array = ending.get("cards", [])
		a.is_true(not cards.is_empty(), "choice %s reaches an authored ending" % id)
		for index in cards.size():
			reachable.append(["ending %s card %d" % [String(mapping.get(id, "")), index + 1], String(cards[index])])
	a.equals(open, 3, "three doors are open to any record")
	for item in reachable:
		var lower := String(item[1]).to_lower()
		for claim in CLAIMS:
			a.is_true(not lower.contains(claim), "%s, open to any record, says '%s': '%s'" % [item[0], claim, item[1]])
	# Shift three's copy names the standard MV-11 renews under, which is the
	# same whatever was filed.
	var third := Story.load_json(String(Story.chapter_paths()[2]))
	a.is_true(String((third.get("conclusion_copy", {}) as Dictionary).get("body", "")).contains("OH-0092"),
		"shift three's filed copy names OH-0092")
