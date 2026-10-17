extends RefCounted

## Holm owns "the ninety seconds missing off the row camera at 02:41" (R3-06
## part B, item 2). The player has to have been able to see that gap before
## she claims it: a free read (no time spent) that nothing set by
## questioning her unlocks.

const Story := preload("res://tests/story_lookup.gd")
const CHAPTER_3 := "res://content/chapter_3.json"


func run(a) -> void:
	var chapter := Story.load_json(CHAPTER_3)
	var claim := Story.interaction(chapter, "question_holm")
	a.is_true(String(claim.get("text", "")).contains("02:41"), "Holm's claim names 02:41")
	var after_holm: Array = claim.get("set", [])
	var setups: Array[String] = []
	for entry in chapter.get("interactions", []):
		var read := entry as Dictionary
		if bool(read.get("advances_time", true)) or not String(read.get("text", "")).contains("02:41"):
			continue
		var gated := false
		for flag in read.get("requires", []):
			gated = gated or after_holm.has(flag)
		if not gated:
			setups.append(String(read.get("id", "")))
	a.is_true(not setups.is_empty(), "a free read shows the 02:41 gap before Holm claims it")
