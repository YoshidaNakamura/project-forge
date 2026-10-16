extends RefCounted

## Mara's four signatures are what "stay with Mara" (linger_mara) spends an
## action to hear (R3-06 part B, item 3). Her alarm line fires for everyone
## at action 3, so it must not say them first; and the two places that count
## her signatures give one span (crew_ledger said "since her transfer",
## linger_mara "in two years").

const Story := preload("res://tests/story_lookup.gd")
const CHAPTER_1 := "res://content/chapter_1.json"


func run(a) -> void:
	var chapter := Story.load_json(CHAPTER_1)
	var alarm := ""
	for threshold in chapter.get("thresholds", []):
		if String((threshold as Dictionary).get("id", "")) == "alarm_state":
			alarm = String((threshold as Dictionary).get("npc_line", ""))
	var linger := String(Story.interaction(chapter, "linger_mara").get("text", ""))
	a.is_true(not alarm.is_empty() and not linger.is_empty(), "chapter 1 has Mara's alarm line and linger_mara")
	var heard := Story.sentences(alarm)
	for sentence in Story.sentences(linger):
		a.is_true(not heard.has(sentence), "Mara's alarm line and linger_mara both say '%s'" % sentence)
	a.is_true(not alarm.to_lower().contains("signed four"), "the alarm line leaves the four signatures to linger_mara")
	var ledger := String(Story.clue(chapter, "crew_ledger").get("body", ""))
	a.is_true(ledger.contains("since her transfer") and linger.contains("since her transfer"),
		"crew_ledger and linger_mara count her signatures over one span")
