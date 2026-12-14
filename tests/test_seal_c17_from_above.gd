extends RefCounted

## T38 (Game Lab, 14/12/2026): the suite locks T34's SEAL C-17 bug ("I walked
## right up to the glowing sign from above and pressed E. Nothing happened",
## r/browser_gaming 13/12) with a real walk, not only the paper measure in
## test_seal_reach.gd.
##
## The walk needs real physics frames (the probe's area_entered only fires on a
## physics step), and run_tests.gd runs every suite synchronously inside
## _initialize, where no frame ever passes. So this suite runs
## tests/t34_seal_from_above_probe.gd in its own headless Godot process, the
## same binary and project as the suite, and reads its verdict: intro skipped
## with ESC, opening skipped, briefing read with ENTER, the worker walks on
## held keys onto the seal from above (three spots), from the left and from
## below, and every real E press must ask for seal_c17.
##
## Not blind: the same probe with T34_FALSIFY=1 (the seal's zone put back to
## the 24x24 box it had before 13/12) must fail, on the three walks from above
## and only those.

const PROBE := "res://tests/t34_seal_from_above_probe.gd"
const FROM_ABOVE := ["from above, centre", "from above, left end", "from above, right end"]
const ALSO := ["from the left side", "from below (control)"]


func _run_probe(falsify: bool) -> Dictionary:
	var args := PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE,
	])
	var before := OS.get_environment("T34_FALSIFY")
	OS.set_environment("T34_FALSIFY", "1" if falsify else "0")
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), args, output, true)
	if before.is_empty():
		OS.unset_environment("T34_FALSIFY")
	else:
		OS.set_environment("T34_FALSIFY", before)
	return {"code": code, "text": "\n".join(output)}


func _walk_line(text: String, walk: String) -> String:
	# Windows hands the probe's stdout back with "\r\n" line ends (T39).
	for line in text.replace("\r\n", "\n").split("\n"):
		if line.begins_with("T34 %s:" % walk):
			return line
	return ""


func run(a) -> void:
	a.is_true(FileAccess.file_exists(PROBE), "the T34 walk probe is in the project")
	var real := _run_probe(false)
	var text: String = real["text"]
	a.equals(int(real["code"]), 0, "the C-17 walk probe passes (exit code)\n%s" % text)
	a.is_true(text.contains("T34 PASSED"), "the C-17 walk probe says T34 PASSED")
	a.is_true(not text.contains("SCRIPT ERROR"), "the C-17 walk probe runs without a script error")
	for walk in FROM_ABOVE + ALSO:
		var line := _walk_line(text, walk)
		a.is_true(line.ends_with("E asked for seal_c17"), "walking %s, E asks for SEAL C-17 ('%s')" % [walk, line])

	var old := _run_probe(true)
	var old_text: String = old["text"]
	a.is_true(old_text.contains("T34 FALSIFY"), "the falsify run puts the old zone back")
	a.equals(int(old["code"]), 1, "with the pre-13/12 zone the probe fails (exit code)")
	for walk in FROM_ABOVE:
		var line := _walk_line(old_text, walk)
		a.is_true(line.ends_with("E asked for nothing (a miss)"), "old zone, %s: E misses, as reported ('%s')" % [walk, line])
	for walk in ALSO:
		var line := _walk_line(old_text, walk)
		a.is_true(line.ends_with("E asked for seal_c17"), "old zone, %s: still answers, as the reporter found ('%s')" % [walk, line])
