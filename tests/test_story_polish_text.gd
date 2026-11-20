extends RefCounted

## The free-model reviews' text items (polish sprint, group 3; the triage in
## docs/reviews/external/2026-10-17-free-models.md), each checked where the
## player reads it.
##
## GLM line edits 1-5, 9 and 11 as given; 6, 7 and 10 taken near; 8 and 12
##   not taken (12 is on the must-not-change list: "it did not need to.").
## Glosses: the first ORIG-ACC and sublot (shift 1's manifest), the first
##   retention class (shift 3's rack), and a plainer "residue" that stays
##   the certificate's lie - the archive read says none went into both
##   series just after naming the one that did.
## The full HOW THE SHIFT RUNS page in shift 1 only; shifts 2 and 3 a line.
## The first free read in Bay C states the contradiction: CLEAR beside a
##   seal that was cut.

const Story := preload("res://tests/story_lookup.gd")
const FairPlay := preload("res://tests/test_story_fair_play.gd")


func run(a) -> void:
	var one := Story.load_json("res://content/chapter_1.json")
	var two := Story.load_json("res://content/chapter_2.json")
	var three := Story.load_json("res://content/chapter_3.json")
	var endings := FileAccess.get_file_as_string("res://content/endings.json")

	var override := String(Story.clue(one, "manifest_override").get("body", ""))
	a.is_true(override.contains("The operator field is blank, not masked — nothing was ever typed there."), "GLM 2")
	a.is_true(override.contains("so no card at his desk can authorise a K-BLACK transfer."), "GLM 3")
	a.is_true(String(Story.clue(two, "index_fail").get("body", "")).contains("a food minimum of 60 per cent."), "GLM 4")
	a.is_true(String(Story.interaction(two, "open_sample_bay").get("text", "")).contains("and no field on it is for food."), "GLM 5")
	a.is_true(String(Story.clue(three, "clearance_pair").get("body", "")).contains("OH-0092 cannot be opened through the crew listing"), "GLM 9")
	var archive := String(Story.interaction(three, "resolve_concordance").get("text", ""))
	a.is_true(archive.contains("so it answers whatever it is asked."), "GLM 11")
	a.is_true(FileAccess.get_file_as_string("res://tools/export_script.py").contains("Each entry is a fixture or a person"), "GLM 1")
	a.is_true(String((three.get("briefing", {}) as Dictionary).get("text", "")).contains("so you work the row under the hold"), "GLM 7")
	a.is_true(endings.contains("it did not need to."), "GLM 12 not taken: the line is on the must-not-change list")

	var manifest := String(Story.interaction(one, "reconcile_manifest").get("text", ""))
	a.is_true(manifest.contains("A sublot is one share of a lot; ORIG-ACC names the accession the lot was first shelved under."),
		"The first sublot and ORIG-ACC are glossed where they first appear")
	var rack := String(Story.interaction(three, "log_transfer_rack").get("text", ""))
	a.is_true(rack.contains("Its retention class says how long the file is kept and how it is closed."),
		"The first retention class is glossed on shift 3's first commit")
	var seen := FairPlay.guaranteed_text(three)
	a.is_true(seen.contains("RESIDUE 0: no accession, it says, went into both."),
		"Every shift 3 filer reads what RESIDUE 0 claims")
	a.is_true(seen.contains("The placard's VG-0009 returns two live successors: EV-0114 and OH-0092."),
		"just after the line that shows it false")
	a.is_true(String(Story.clue(three, "concordance_hit").get("body", "")).contains("residue being any accession that went into both series"),
		"and the certificate's own definition is plain")

	var full := String((one.get("briefing", {}) as Dictionary).get("time_rule", ""))
	a.equals(full, "Walking, reading and the case board cost nothing. Anything marked COMMIT spends one of tonight's {actions} actions.",
		"Shift 1's rule page is the two rules a first COMMIT needs (batch 54)")
	for chapter in [two, three]:
		var reminder := String((chapter.get("briefing", {}) as Dictionary).get("time_rule", ""))
		a.is_true(reminder.begins_with("As before: only COMMIT spends tonight's {actions} actions."),
			"%s: a later shift has a one-line reminder (got '%s')" % [chapter.get("id", ""), reminder])
		# Two thirds of shift one's rule page as it was before batch 54 cut it
		# (218 characters): the bound the reminders were written to.
		a.is_true(reminder.length() < 146, "%s: and it is short" % chapter.get("id", ""))

	var lamp := String(Story.interaction(one, "read_seal_lamp").get("text", ""))
	a.is_true(lamp.contains("BAY C · LANE 2 · CLEAR") and lamp.contains("the seal it vouches for was cut, and has been laid again in one fresh stripe."),
		"The lamp read states the contradiction (got '%s')" % lamp)
