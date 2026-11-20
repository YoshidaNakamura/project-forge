extends RefCounted

## The one free choice per shift, made visible (R4 story pass, P6).
##
## Each shift has two side scenes that rule each other out. The early one
## used to open before the later one existed, so a player spent the shift's
## one side scene before knowing there was a second to pass over. Both now
## open together, only once the chain's last step is done, and the briefing's
## time rule says there is room for one.
##
## Walked over every order of play each chapter allows (the gate the player
## walks, conditions_met, as test_time_is_spent does), it proves:
##   1. no side scene is open before the filing is;
##   2. once the filing is open, both are, together;
##   3. a side scene decides nothing - its clue is not report-valid, no report
##      needs it, and no action requires a flag it sets;
##   4. the budget allows the chain, one side scene and the report;
##   5. every alarm fires at its own action on every path that reaches it;
##   6. under the lockdown (report_only) the report still files.

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const ChapterState := preload("res://scripts/core/chapter_state.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const InteractionControllerScript := preload("res://scripts/interaction/interaction_controller.gd")
const Story := preload("res://tests/story_lookup.gd")

const TIME_RULE_LINE := "Before you file, there is room for one thing nobody asked you to do."
## The shift that says the line at the step that opens its side scenes.
const LINE_AT_THE_OPENER := "cargo_seal_breach"
## Each shift's side scenes and the chain step that opens them.
const SIDE_SCENES := {
	"cargo_seal_breach": [["linger_mara", "pull_berth_receipt"], "audit_recovered"],
	"hydroponics_second_growth": [["trace_return_line", "press_rask"], "bay_opened"],
	"genetics_common_stock": [["read_cell_names", "ask_holm_trail"], "holm_questioned"],
}


func run(a) -> void:
	var checked := 0
	for path in Story.chapter_paths():
		var loaded: Dictionary = ContentLoader.load_chapter(String(path))
		a.equals(loaded.get("ok", false), true, "%s should load" % path)
		if not loaded.get("ok", false):
			continue
		var content: Dictionary = loaded["value"]
		_check_authoring(a, content)
		_explore(a, content)
		checked += 1
	a.equals(checked, SIDE_SCENES.size(), "every shift's side scenes were walked")


func _side_actions(content: Dictionary) -> Array:
	var sides: Array = []
	for entry in content.get("interactions", []):
		var action: Dictionary = entry
		if (action.get("set", []) as Array).has("side_channel_spent"):
			sides.append(action)
	return sides


func _check_authoring(a, content: Dictionary) -> void:
	var id := String(content.get("id", ""))
	var time_rule := String(content.get("briefing", {}).get("time_rule", ""))
	a.is_true(SIDE_SCENES.has(id), "%s: its side scenes are listed here" % id)
	if not SIDE_SCENES.has(id):
		return
	if id == LINE_AT_THE_OPENER:
		# Shift one says it where the two scenes open, not on the rule page
		# (batch 54: the opening cards were cut, the line moved, not dropped).
		var opened_by := ""
		for entry in content.get("interactions", []):
			if ((entry as Dictionary).get("set", []) as Array).has(String(SIDE_SCENES[id][1])):
				opened_by = String((entry as Dictionary).get("text", ""))
		a.is_true(opened_by.ends_with(TIME_RULE_LINE), "%s: the step that opens the side scenes says there is room for one (got '%s')" % [id, opened_by])
		a.is_true(not time_rule.contains(TIME_RULE_LINE), "%s: and the rule page no longer says it a shift early" % id)
	else:
		a.is_true(time_rule.contains(TIME_RULE_LINE), "%s: the time rule says there is room for one (got '%s')" % [id, time_rule])
	var expected: Array = SIDE_SCENES[id][0]
	var opener := String(SIDE_SCENES[id][1])
	var filing: Array = Story.interaction(content, "submit_report").get("requires", [])
	a.equals(filing, [opener], "%s: the report opens on %s" % [id, opener])
	var sides := _side_actions(content)
	var names: Array = []
	for action in sides:
		names.append(String(action.get("id", "")))
	names.sort()
	var wanted := expected.duplicate()
	wanted.sort()
	a.equals(names, wanted, "%s: two side scenes, the listed ones" % id)

	var required_clues: Dictionary = {}
	for entry in content.get("reports", []):
		for clue_id in (entry as Dictionary).get("required_clues", []):
			required_clues[String(clue_id)] = true
	var required_flags: Dictionary = {}
	for entry in content.get("interactions", []):
		for flag in (entry as Dictionary).get("requires", []):
			required_flags[String(flag)] = true

	for action in sides:
		var side := String(action.get("id", ""))
		a.equals(action.get("requires", []), [opener],
			"%s: %s opens with the filing, on %s alone" % [id, side, opener])
		a.is_true((action.get("forbids", []) as Array).has("side_channel_spent"),
			"%s: %s rules the other out" % [id, side])
		a.is_true((action.get("forbids", []) as Array).has("report_only"),
			"%s: %s closes under the lockdown" % [id, side])
		for clue_id in action.get("grant_clues", []):
			var clue := Story.clue(content, String(clue_id))
			a.equals(clue.get("valid_for_report", true), false,
				"%s: %s's clue %s is not report-valid" % [id, side, clue_id])
			a.is_true(not required_clues.has(String(clue_id)),
				"%s: no report requires %s's clue %s" % [id, side, clue_id])
		for flag in action.get("set", []):
			a.is_true(not required_flags.has(String(flag)),
				"%s: no action requires %s, which %s sets" % [id, flag, side])


func _explore(a, content: Dictionary) -> void:
	var id := String(content.get("id", ""))
	var interactions: Array = content.get("interactions", [])
	var budget := int(content.get("action_budget", 0))
	var sides := _side_actions(content)
	var report := Story.interaction(content, "submit_report")
	var controller = InteractionControllerScript.new()
	var seen: Dictionary = {"": true}
	var frontier: Array = [[]]
	var early: Array = []
	var apart: Array = []
	var unfiled_lockdown: Array = []
	var late_alarm: Array = []
	var chain_side_report := false
	while not frontier.is_empty():
		var applied: Array = frontier.pop_back()
		var state = _replay(content, applied)
		var filing_open: bool = controller.conditions_met(report, state.flags)
		var side_spent: bool = state.flags.has("side_channel_spent")
		var reported: bool = state.flags.has("report_submitted")
		var open_sides := 0
		for side in sides:
			if controller.conditions_met(side, state.flags):
				open_sides += 1
		if open_sides > 0 and not filing_open and not reported:
			early.append(applied)
		if filing_open and not side_spent and not state.flags.has("report_only") and open_sides != sides.size():
			apart.append(applied)
		if state.flags.has("report_only") and not reported and not filing_open:
			unfiled_lockdown.append(applied)
		for threshold in content.get("thresholds", []):
			var at := int((threshold as Dictionary).get("at_action", 0))
			var fired: bool = String((threshold as Dictionary).get("id", "")) in state.triggered_thresholds
			if fired != (state.action_count >= at):
				late_alarm.append([applied, (threshold as Dictionary).get("id", "")])
		if reported and side_spent and state.action_count <= budget:
			chain_side_report = true
		for item in interactions:
			var action: Dictionary = item
			if String(action.get("id", "")) in applied:
				continue
			if not controller.conditions_met(action, state.flags):
				continue
			var next: Array = applied.duplicate()
			next.append(String(action.get("id", "")))
			next.sort()
			var key := ",".join(next)
			if not seen.has(key):
				seen[key] = true
				frontier.append(next)
	a.equals(early.size(), 0, "%s: a side scene opens before the filing does, e.g. %s" % [id, str(early.slice(0, 1))])
	a.equals(apart.size(), 0, "%s: with the filing open the side scenes are not both on offer, e.g. %s" % [id, str(apart.slice(0, 1))])
	a.equals(unfiled_lockdown.size(), 0, "%s: under the lockdown the report cannot be filed, e.g. %s" % [id, str(unfiled_lockdown.slice(0, 1))])
	a.equals(late_alarm.size(), 0, "%s: an alarm missed its action, e.g. %s" % [id, str(late_alarm.slice(0, 1))])
	a.is_true(chain_side_report, "%s: the chain, one side scene and the report fit the budget of %d" % [id, budget])


func _replay(content: Dictionary, applied: Array):
	var state = ChapterState.new()
	state.configure(content.get("thresholds", []), int(content.get("action_budget", 0)))
	for item in content.get("interactions", []):
		if String((item as Dictionary).get("id", "")) in applied:
			state.apply_interaction(InteractionResult.from_content(item))
	return state
