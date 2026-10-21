extends RefCounted

## A replay keeps each earlier shift's newest filing. The last finished run
## filed shift one wrong; the player replays shift one and files it right,
## then, before finishing the run, goes back to the title and replays shift
## three. Shift three used to inherit the last finished run's record whole -
## shift one wrong again - because the run in progress did not cover every
## earlier shift (QA, 21/10). Now each earlier shift takes the run in
## progress's filing where it has one, and the last finished run's otherwise.

const ProgressService := preload("res://scripts/app/progress_service.gd")


func run(a) -> void:
	var path := "user://replay_fixed_probe_%d.json" % Time.get_ticks_usec()
	var progress = ProgressService.new(path)
	var finished := [
		{"chapter_id": "one", "hypothesis": "wrong_1", "is_canonical": false},
		{"chapter_id": "two", "hypothesis": "right_2", "is_canonical": true},
		{"chapter_id": "three", "hypothesis": "right_3", "is_canonical": true},
	]
	progress.record_ending("obedience", finished)

	# Shift one replayed and filed right; shift two not yet filed.
	var current := [{"chapter_id": "one", "hypothesis": "right_1", "is_canonical": true}]
	progress.request_replay(2, current)
	var request: Dictionary = progress.consume_replay_request()
	var kept: Array = request.get("pillars", [])
	a.equals(kept.size(), 2, "Replaying shift three keeps two earlier shifts")
	if kept.size() == 2:
		a.equals(String(kept[0].get("hypothesis", "")), "right_1",
			"Shift one keeps the filing just corrected, not the last run's")
		a.equals(String(kept[1].get("hypothesis", "")), "right_2",
			"Shift two, not refiled, keeps the last finished run's")

	# The run in progress covering every earlier shift still wins outright.
	var full := [
		{"chapter_id": "one", "hypothesis": "right_1", "is_canonical": true},
		{"chapter_id": "two", "hypothesis": "wrong_2", "is_canonical": false},
	]
	progress.request_replay(2, full)
	kept = progress.consume_replay_request().get("pillars", [])
	a.equals(kept.size(), 2, "A covering run in progress hands on both shifts")
	if kept.size() == 2:
		a.equals(String(kept[1].get("hypothesis", "")), "wrong_2", "including its own shift two")

	# Nothing in progress: the last finished run stands in.
	progress.request_replay(1, [])
	kept = progress.consume_replay_request().get("pillars", [])
	a.equals(kept.size(), 1, "With nothing in progress the last run's shift one is kept")
	if kept.size() == 1:
		a.equals(String(kept[0].get("hypothesis", "")), "wrong_1", "as it was filed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
