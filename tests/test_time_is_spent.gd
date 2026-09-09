extends RefCounted

## Time has to be a resource, not a progress bar.
##
## The audit's deepest finding: every chapter offered exactly as many actions
## as its budget allowed, in exactly one legal order. Nothing could be spent
## wrongly, so nothing was being spent at all. The fix is authored scarcity -
## more committable actions than the budget permits - and scarcity is exactly
## the kind of change that can strand a player, so this guard explores EVERY
## order of play a chapter allows and proves four things about the whole tree:
##
##   1. No reachable state is stuck: wherever the player stops spending, the
##      report is still reachable. A single counter-example is a shipped
##      soft-lock.
##   2. The budget holds: no order of legal moves can spend past it.
##   3. Scarcity is real: every chapter offers more advancing actions than its
##      budget allows, so choosing IS the mechanic.
##   4. The choice shows: two complete runs of the same chapter can end with
##      different evidence collected.
##
## It walks the same gate the player walks - conditions_met - so what it
## proves is the reachable game, not the trusting internals.

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const ChapterState := preload("res://scripts/core/chapter_state.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const InteractionControllerScript := preload("res://scripts/interaction/interaction_controller.gd")

const CHAPTER_LIST_PATH := "res://content/chapters.json"


func run(a) -> void:
	var paths: Array = _chapter_paths()
	a.is_true(paths.size() >= 3, "The chapter list should be readable")
	for path in paths:
		var loaded: Dictionary = ContentLoader.load_chapter(String(path))
		a.equals(loaded.get("ok", false), true, "%s should load: %s" % [path, str(loaded.get("error", ""))])
		if not loaded.get("ok", false):
			continue
		_explore_chapter(a, loaded["value"])


func _explore_chapter(a, content: Dictionary) -> void:
	var id := String(content.get("id", ""))
	var interactions: Array = content.get("interactions", [])
	var budget := int(content.get("action_budget", 0))

	var advancing := 0
	for item in interactions:
		if bool((item as Dictionary).get("advances_time", false)):
			advancing += 1
	a.is_true(
		advancing > budget,
		"%s: only %d advancing actions against a budget of %d - nothing is being chosen" % [
			id, advancing, budget,
		]
	)

	# Breadth-first over applied-sets. Each state is the sorted list of applied
	# interaction ids; flags and count are replayed from it, which keeps the
	# state space honest to the engine rather than to a model of it.
	var controller = InteractionControllerScript.new()
	var seen: Dictionary = {}
	var frontier: Array = [[]]
	seen[""] = true
	var stuck: Array = []
	var overspent := false
	var endings_evidence: Dictionary = {}

	while not frontier.is_empty():
		var applied: Array = frontier.pop_back()
		var state = _replay(content, applied)
		if state.action_count > budget:
			overspent = true
			continue

		var moves := 0
		for item in interactions:
			var action: Dictionary = item
			if String(action.get("id", "")) in applied:
				continue
			if not controller.conditions_met(action, state.flags):
				continue
			moves += 1
			var next: Array = applied.duplicate()
			next.append(String(action.get("id", "")))
			next.sort()
			var key := ",".join(next)
			if not seen.has(key):
				seen[key] = true
				frontier.append(next)

		if moves == 0:
			if state.flags.has("report_submitted"):
				var clues: Array = _clues_of(content, applied)
				endings_evidence[",".join(clues)] = true
			else:
				stuck.append(applied)

	a.equals(
		overspent,
		false,
		"%s: some order of legal moves spends past the budget of %d" % [id, budget]
	)
	a.equals(
		stuck.size(),
		0,
		"%s: %d reachable dead ends where the report can no longer be filed, e.g. %s" % [
			id, stuck.size(), str(stuck[0]) if not stuck.is_empty() else "-",
		]
	)
	a.is_true(
		endings_evidence.size() >= 2,
		"%s: every complete run collects identical evidence - the choice is not showing" % id
	)


func _replay(content: Dictionary, applied: Array):
	var state = ChapterState.new()
	state.configure(content.get("thresholds", []), int(content.get("action_budget", 0)))
	for item in content.get("interactions", []):
		if String((item as Dictionary).get("id", "")) in applied:
			state.apply_interaction(InteractionResult.from_content(item))
	return state


func _clues_of(content: Dictionary, applied: Array) -> Array:
	var clues: Array = []
	for item in content.get("interactions", []):
		if String((item as Dictionary).get("id", "")) in applied:
			for clue_id in (item as Dictionary).get("grant_clues", []):
				clues.append(String(clue_id))
	clues.sort()
	return clues


func _chapter_paths() -> Array:
	if not FileAccess.file_exists(CHAPTER_LIST_PATH):
		return []
	var file := FileAccess.open(CHAPTER_LIST_PATH, FileAccess.READ)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	return (parsed as Dictionary).get("chapters", [])
