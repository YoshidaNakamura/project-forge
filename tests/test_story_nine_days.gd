extends RefCounted

## Rask's last word in shift two is a promise: "Come back in nine days and
## look at where the line is." (R4 story pass, P8; L2). Shift three opens
## nine days on, so its briefing says where the line is.

const Story := preload("res://tests/story_lookup.gd")


func run(a) -> void:
	var paths := Story.chapter_paths()
	a.is_true(paths.size() >= 3, "three shifts are registered")
	if paths.size() < 3:
		return
	var second := Story.load_json(String(paths[1]))
	var promise := String((second.get("conclusion_copy", {}) as Dictionary).get("npc_line", ""))
	a.is_true(promise.contains("nine days"), "Rask sends you away for nine days: '%s'" % promise)
	var briefing := String((Story.load_json(String(paths[2])).get("briefing", {}) as Dictionary).get("text", ""))
	a.is_true(briefing.contains("Nine days on") and briefing.contains("Bank A"),
		"shift three's briefing says where the line is, nine days on: '%s'" % briefing)
