extends RefCounted

## A side channel's clue never reaches the board (valid_for_report false, no
## node), so the only words of it a player reads are the interaction's text
## (R3-06 part B, item 4). Its payoff has to be there: each phrase below is
## in the clue's body and in the text shown. Round 3 found three written and
## never shown - Ilyan's family on the receipt, the programme answering
## Rask's culls, the return line's far side. Every side channel in every chapter must be listed.

const Story := preload("res://tests/story_lookup.gd")

const PAYOFFS := {
	"pull_berth_receipt": ["wife and two children", "That is what his silence cost."],
	"linger_mara": ["a hearing stands the whole crew"],
	"trace_return_line": ["measuring what the water carries out"],
	# R4: Bank B is the un-dosed bank, so the programme plants more of the
	# line rather than raising a dose it never gets.
	"press_rask": ["underperformance", "more of the line"],
	"read_cell_names": ["the older ones crossed out"],
	"ask_holm_trail": ["her predecessors"],
}


func run(a) -> void:
	var seen: Array[String] = []
	for path in Story.chapter_paths():
		var chapter := Story.load_json(path)
		for entry in chapter.get("interactions", []):
			var action := entry as Dictionary
			if not (action.get("set", []) as Array).has("side_channel_spent"):
				continue
			var id := String(action.get("id", ""))
			seen.append(id)
			a.is_true(PAYOFFS.has(id), "%s: side channel %s names its payoff here" % [path, id])
			var granted: Array = action.get("grant_clues", [])
			a.is_true(granted.size() == 1, "%s: side channel %s grants one clue" % [path, id])
			if granted.size() != 1 or not PAYOFFS.has(id):
				continue
			var body := String(Story.clue(chapter, String(granted[0])).get("body", ""))
			var shown := String(action.get("text", ""))
			for phrase in PAYOFFS[id]:
				a.is_true(body.contains(phrase), "%s: clue %s carries '%s'" % [path, granted[0], phrase])
				a.is_true(shown.contains(phrase), "%s: %s shows its payoff '%s'" % [path, id, phrase])
	a.equals(seen.size(), PAYOFFS.size(), "every side channel in the table exists (%s)" % ", ".join(seen))
