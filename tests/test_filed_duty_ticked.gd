extends RefCounted

## Once the report is filed, the HUD's "File the report" line is ticked.
## Written by Claude (System Asus) on 13/12/2026 before any fix, from Asus's
## own run of build 108 on itch (16:57): on the REPORT FILED - SHIFT ONE card
## the duty list still showed "[B] File the report", the one line left
## unticked on a finished shift. After submit_report is committed the last
## duty line is "[x] " and the same words (no new string to translate), with
## no key in its bracket; before filing it is the line with the key, as it was.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var h = load("res://tests/test_run_ending_flow.gd").new()
	var main = h._boot(a, "user://saves_test_filed_duty_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	h._drain(main)
	h._work_the_shift(main, false)
	main._refresh_duty_panel()
	var before: PackedStringArray = main.hud.duty_label.text.split("\n")
	a.equals(before[before.size() - 1], main.hud.tr(main.hud.FILE_LINE), "before filing: the line with the board key, as it was")
	main._record_pillar(h._hypothesis(main, true))
	var report_action: Dictionary = main._find_interaction("submit_report")
	a.is_true(not report_action.is_empty(), "shift one has a report to file")
	main.commit_interaction(InteractionResult.from_content(report_action))
	a.is_true("submit_report" in main.chapter.applied_interactions, "the report is filed")
	var ticked: String = "[x] " + String(main.hud.tr(main.hud.FILE_LINE)).substr(4)
	var after: PackedStringArray = main.hud.duty_label.text.split("\n")
	a.equals(after[after.size() - 1], ticked, "after filing, with no refresh asked for: the line is ticked")
	main._refresh_duty_panel()
	after = main.hud.duty_label.text.split("\n")
	a.equals(after[after.size() - 1], ticked, "and a later refresh keeps it ticked")
	a.equals(after.size(), before.size(), "no line is added or lost")
	h._cleanup(main)
