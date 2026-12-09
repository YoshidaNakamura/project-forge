extends RefCounted

## Lô 18 (the first minute, CrazyGames box 4): the first-step line comes a
## moment after the key strip goes, not 15 seconds later. Spec: lo18\t1\TASK.md.

func run(a) -> void:
	var script := load("res://scripts/app/main.gd") as Script
	var consts: Dictionary = script.get_script_constant_map()
	a.is_true(consts.has("CONTROLS_STRIP_S"), "Main names how long the key strip stays (CONTROLS_STRIP_S)")
	var strip := float(consts.get("CONTROLS_STRIP_S", -1.0))
	var hint := float(consts.get("FIRST_STEP_HINT_S", -1.0))
	a.equals(strip, 25.0, "The strip still stays 25 s")
	a.is_true(hint > strip, "The first-step line waits until the strip has gone (%.1f > %.1f)" % [hint, strip])
	a.is_true(hint <= strip + 2.0, "...and comes within 2 s of it, not 15 s later (%.1f)" % hint)
	a.equals(typeof(consts.get("FIRST_STEP_HINT_S")), TYPE_FLOAT, "FIRST_STEP_HINT_S stays a float")
	# Untouched neighbours.
	a.equals(float(consts.get("FIRST_STEP_RETRY_S", -1.0)), 10.0, "FIRST_STEP_RETRY_S unchanged")
	a.equals(int(consts.get("FIRST_STEP_HINT_MS", -1)), 6000, "FIRST_STEP_HINT_MS unchanged")
	a.equals(String(consts.get("FIRST_STEP_HINT", "")), "FIRST STEP: WALK UP TO %s, PRESS E", "The hint's words (09/12: UP says which way)")
	# The strip is shown for that constant, not a second literal.
	var source := script.source_code
	var at := source.find("func _offer_controls")
	var body := source.substr(at, source.find("\nfunc ", at + 10) - at) if at >= 0 else ""
	a.is_true(body.contains("show_controls(CONTROLS_STRIP_S)"), "_offer_controls shows the strip for CONTROLS_STRIP_S")
	a.is_true(not body.contains("25.0"), "...with no 25.0 literal left there")
