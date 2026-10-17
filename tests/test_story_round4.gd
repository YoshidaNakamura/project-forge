extends RefCounted

## The round 4 review's text items (docs/reviews/round4.md, group 5), each
## checked where a filer reads it.
##
## R4-05  the link "a handler's hours are set by OH-0092" lived only in the
##        clearance card's body: the cross-check's own words now say it.
## R4-06  the handler who signs for the rack was MV-11, while the locker read
##        makes 11 a cell number ("the first cell plate reads 07", "cell 11 is
##        a mass figure"): the handler's number is a plated locker's.
## R4-14  the shutter has dropped before the cell names are read: nothing in
##        seven "watches" the player.
## R4-15  the clearance card leads with the standard that governs, so its
##        eligibility marker's VG-0031 does not read as a second programme.
## R4-16  shift three's conclusions ask for the same slots, so neither the
##        "report ready" moment nor the slot lists pick the answer.
## R4-18  the receipt side scene names what it paid for (his silence), and
##        does not half-confirm the decoy's motive.
## R4-34  the cache ties badge MV-04 to Mara by name.

const Story := preload("res://tests/story_lookup.gd")
const FairPlay := preload("res://tests/test_story_fair_play.gd")


func run(a) -> void:
	var one := Story.load_json("res://content/chapter_1.json")
	var three := Story.load_json("res://content/chapter_3.json")
	var seen_three: String = FairPlay.guaranteed_text(three)

	a.is_true(seen_three.contains("MV-06: Class 3, forty hours, governing OH-0092."),
		"R4-05: every shift 3 filer reads that OH-0092 governs the handler's hours")

	for path in Story.chapter_paths() + ["res://content/endings.json"]:
		a.equals(FileAccess.get_file_as_string(String(path)).contains("MV-11"), false,
			"R4-06: %s names no MV-11" % path)
	var lockers := String(Story.interaction(three, "read_locker_row").get("text", ""))
	a.is_true(lockers.contains("six plated 01 to 06") and lockers.contains("The first cell plate reads 07."),
		"R4-06: the plated lockers run 01 to 06 and the cells start at 07")
	var card := String(Story.clue(three, "clearance_pair").get("body", ""))
	a.is_true(card.begins_with("HANDLER MV-06. Governing OH-0092 (ORIG-ACC VG-0009 per index)."),
		"R4-06, R4-15: the card is MV-06's and leads with the standard that governs it (got '%s')" % card.left(80))
	a.is_true(card.contains("ORIG-ACC VG-0031"), "the eligibility marker keeps its VG-0031 (the lineage level)")

	var names := String(Story.interaction(three, "read_cell_names").get("text", ""))
	a.equals(names.contains("watches you"), false, "R4-14: nothing behind the dropped shutter watches you")
	a.is_true(names.contains("Behind the dropped shutter"), "R4-14: the shutter is down while the names are read")

	var slots: Array = []
	for entry in three.get("reports", []):
		var wanted: Array = ((entry as Dictionary).get("required_slots", []) as Array).duplicate()
		wanted.sort()
		slots.append(wanted)
	a.is_true(slots.size() == 3 and slots[0] == slots[1] and slots[1] == slots[2],
		"R4-16: shift 3's three conclusions ask for the same slots (got %s)" % str(slots))

	var receipt := String(Story.interaction(one, "pull_berth_receipt").get("text", ""))
	a.is_true(receipt.contains("That is what his silence cost."), "R4-18: the receipt was the price of his silence")
	a.equals(receipt.contains("That is what it cost."), false, "R4-18: and no longer the price of the transfer")

	var cache := String(Story.interaction(one, "recover_audit").get("text", ""))
	a.is_true(cache.contains("23:18 outer cage, badge MV-04 (VALE, M.)"), "R4-34: the cache names MV-04's holder")
