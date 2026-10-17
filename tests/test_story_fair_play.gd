extends RefCounted

## Every false conclusion is refuted by words every filer has read (R4 story
## pass, P1 and P3). A careful blind solver filed shift three wrong because
## both of its false conclusions were largely true and nothing every player
## sees ruled them out. So: each false conclusion here names the lines that
## refute it, and each line must stand in what the shift guarantees a filer
## has seen - the briefing, and the prompt and text of every action on the
## chain the filing requires (followed back through `requires` to the action
## that `set`s each flag), and the line of every alarm that fires before the
## chain is done. Optional reads and side channels do not count: a player can
## file without them. Evidence bodies on the board do not count either - a
## filer pins some cards, not necessarily every one.
##
## docs/reviews/r4-story-pass.md carries the same table, with the proving
## chain of each true conclusion.

const Story := preload("res://tests/story_lookup.gd")

const REFUTED := {
	"res://content/chapter_1.json": {
		# Mara pushed BIO-6 out: at 23:14 the cradle is empty with her outside
		# the shut cage; the transfer (23:14) and the seal's certificate
		# (23:16) come before her badge opens the cage at 23:18.
		"mara_sabotage": [
			"Cradle 2-4 empty, clamps standing open, lane lock shut. Mara Vale in the aisle beyond the boundary line with a hand cart, the cage between her and the cradle shut.",
			"She went in at 23:18, she says, after the cradle was already empty",
			"23:14 transfer verified | 23:16 seal C-17 certificate",
			"23:18 outer cage, badge MV-04",
		],
		# Ilyan ran it himself on his countersign: he is off the floor from
		# 23:00, his name was on the page before the transfer line, the
		# transfer is K-BLACK and his card has lost K-BLACK, and the cache
		# names the lane's key: C0-ASH.
		"ilyan_transfer": [
			"I am off the floor from twenty-three hundred",
			"The transfer line is printed over the countersign ink, not under it.",
			"CLASS K-BLACK",
			"K-BLACK is struck through and never replaced.",
			"23:12 lane power, Lane 2, key C0-ASH, class K-BLACK",
			"The operator field your manifest left blank is filled in here: a C0 key, Command's own.",
		],
	},
	"res://content/chapter_2.json": {
		# A food stock that failed and escaped: its tags, printed before it
		# arrived, have no line for food; its mat crosses dry deck against
		# drain and air; its bank's un-dosed feed was built that way.
		"contamination_event": [
			"The tag stock was printed twelve days before the stock arrived, and there is no line on it for food.",
			"The root mat crosses dry deck against the drain and against the air.",
			"Nobody retrofitted this.",
		],
		# Rask fitted the bypass to sink a food trial (R4-35): the collar
		# was never touched, and the tags have no line for food - there was
		# no food trial to sink.
		"rask_sabotage": [
			"The collar paint is unbroken. Nobody retrofitted this.",
			"The tag stock was printed twelve days before the stock arrived, and there is no line on it for food.",
		],
	},
	"res://content/chapter_3.json": {
		# Two programmes, the stock's limit written after the split and copied:
		# both standards are successors of one VG accession, and the VG
		# series is the one the split closed.
		"expendable_subjects": [
			"The placard's VG-0009 returns two live successors: EV-0114 and OH-0092.",
			"closed the VG series into EV and OH",
			"names the accession it was first shelved under",
		],
		# OH-0092 purged: a purge leaves a stone, OH-0092 got a count, and it
		# is live.
		"records_forgery": [
			"A purge gets a stone with the number still on it.",
			"This one got a count.",
			"two live successors: EV-0114 and OH-0092",
		],
	},
}


func run(a) -> void:
	_test_no_tells(a)
	for path in REFUTED:
		var chapter := Story.load_json(path)
		a.is_true(not chapter.is_empty(), "%s loads" % path)
		var seen := guaranteed_text(chapter)
		var reports := {}
		for entry in chapter.get("reports", []):
			reports[String((entry as Dictionary).get("id", ""))] = entry
		for report_id in (REFUTED[path] as Dictionary):
			var report: Dictionary = reports.get(report_id, {})
			a.is_true(not report.is_empty(), "%s: conclusion %s exists" % [path, report_id])
			a.equals(bool(report.get("is_canonical", true)), false, "%s: %s is a false conclusion" % [path, report_id])
			for line in REFUTED[path][report_id]:
				a.is_true(seen.contains(String(line)),
					"%s: every filer reads '%s', which refutes %s" % [path, line, report_id])
		# Every false conclusion the chapter offers has its refutation listed.
		for report_id in reports:
			if not bool((reports[report_id] as Dictionary).get("is_canonical", false)):
				a.is_true((REFUTED[path] as Dictionary).has(report_id),
					"%s: false conclusion %s names what refutes it" % [path, report_id])


## The true conclusion gives itself away by its place or its length in no
## run of shifts (R4, P2): it was listed first and was the longest in every
## shift, so it could be picked without being read.
func _test_no_tells(a) -> void:
	var places := {}
	var longest_everywhere := true
	var shifts := 0
	for path in Story.chapter_paths():
		var reports: Array = Story.load_json(path).get("reports", [])
		var canonical := -1
		var longest := -1
		for index in reports.size():
			var label := String((reports[index] as Dictionary).get("label", ""))
			if bool((reports[index] as Dictionary).get("is_canonical", false)):
				canonical = index
			if longest < 0 or label.length() > String((reports[longest] as Dictionary).get("label", "")).length():
				longest = index
		a.is_true(canonical >= 0, "%s offers a true conclusion" % path)
		places[canonical] = true
		longest_everywhere = longest_everywhere and canonical == longest
		shifts += 1
	a.is_true(shifts >= 3, "three shifts are registered")
	a.is_true(places.size() > 1, "the true conclusion does not stand in the same place in every shift (%s)" % str(places.keys()))
	a.is_true(not longest_everywhere, "the true conclusion is not the longest in every shift")


## The words a filer is guaranteed to have seen: the briefing; the prompt and
## text of each action on the filing's chain; each alarm that fires before
## the chain is done.
static func guaranteed_text(chapter: Dictionary) -> String:
	var parts: Array[String] = []
	var briefing: Dictionary = chapter.get("briefing", {})
	parts.append(String(briefing.get("text", "")))
	var chain := chain_actions(chapter)
	var advancing := 0
	for entry in chain:
		var action: Dictionary = entry
		parts.append(String(action.get("prompt", "")))
		parts.append(String(action.get("text", "")))
		if bool(action.get("advances_time", false)):
			advancing += 1
	for entry in chapter.get("thresholds", []):
		var moment: Dictionary = entry
		if int(moment.get("at_action", 999)) <= advancing:
			parts.append(String(moment.get("npc_line", "")))
	return "\n".join(PackedStringArray(parts))


## The actions the filing requires, followed back: for each flag an action
## requires, the action that sets it (a side channel never does).
static func chain_actions(chapter: Dictionary) -> Array:
	var by_flag := {}
	for entry in chapter.get("interactions", []):
		var action: Dictionary = entry
		if (action.get("set", []) as Array).has("side_channel_spent"):
			continue
		for flag in action.get("set", []):
			by_flag[String(flag)] = action
	var chain: Array = []
	var todo: Array = (Story.interaction(chapter, "submit_report").get("requires", []) as Array).duplicate()
	var done := {}
	while not todo.is_empty():
		var flag := String(todo.pop_back())
		if done.has(flag) or not by_flag.has(flag):
			continue
		done[flag] = true
		var action: Dictionary = by_flag[flag]
		if not chain.has(action):
			chain.append(action)
		todo.append_array(action.get("requires", []))
	return chain
