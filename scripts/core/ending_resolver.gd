extends RefCounted

## The end of the run: four authored choices, four endings, exactly one good.
##
## This is the payoff the whole design defers to. No chapter tells the player
## whether their conclusion was right (spec section 14); the reckoning is here,
## and it arrives as consequence rather than as a score. The good ending is not
## unlocked by picking well at the last moment - it is unlocked by having been
## right three times, and then choosing to act on it.
##
## Pure logic on purpose. It takes the pillars the save already carries and a
## choice id, and returns an ending. No nodes, no tree, no signals: the one
## thing in this game that must never be wrong is trivially testable.

const CONTENT_PATH := "res://content/endings.json"

var content: Dictionary = {}


## The endings, their text in `locale` (ContentLoader.localise: English for
## an empty locale, "en", or any line the overlay lacks).
func load_content(path: String = CONTENT_PATH, locale: String = "") -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "endings content missing: %s" % path}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "could not open %s" % path}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "endings content is not an object"}
	var validation: Dictionary = _validate(parsed as Dictionary)
	if not validation.get("ok", false):
		return validation
	content = parsed as Dictionary
	ContentLoader.localise(content, path, locale)
	return {"ok": true}


## Every choice, in authored order, each marked with whether the player has
## earned it. Locked choices are still shown: the design wants the player to see
## that a door existed, which is the only way a second run means anything.
func choices(pillars: Array) -> Array:
	var earned := all_canonical(pillars)
	var listed: Array = []
	for entry in content.get("choices", []):
		var choice: Dictionary = entry
		var gated := bool(choice.get("requires_all_canonical", false))
		listed.append({
			"id": String(choice.get("id", "")),
			"label": String(choice.get("label", "")),
			"detail": String(choice.get("detail", "")),
			"emblem": String(choice.get("emblem", "")),
			"consequence": String(choice.get("consequence", "")),
			"locked": gated and not earned,
		})
	return listed


## Whether every conclusion the player filed was the canonical one. An empty run
## is not a perfect run - somebody who filed nothing has earned nothing.
func all_canonical(pillars: Array) -> bool:
	if pillars.is_empty():
		return false
	for entry in pillars:
		if typeof(entry) != TYPE_DICTIONARY:
			return false
		if not bool((entry as Dictionary).get("is_canonical", false)):
			return false
	return true


func canonical_count(pillars: Array) -> int:
	var count := 0
	for entry in pillars:
		if typeof(entry) == TYPE_DICTIONARY and bool((entry as Dictionary).get("is_canonical", false)):
			count += 1
	return count


## Choice plus record in, exactly one ending out.
##
## A locked choice resolves as if it were never offered rather than erroring:
## the UI refuses it first, and a save edited by hand should still land
## somewhere authored instead of on a blank screen.
func resolve(pillars: Array, choice_id: String) -> Dictionary:
	var mapping: Dictionary = content.get("mapping", {})
	var resolved_id := choice_id
	if not mapping.has(resolved_id):
		return {"ok": false, "error": "no ending mapped for choice '%s'" % choice_id}
	if _is_gated(resolved_id) and not all_canonical(pillars):
		return {"ok": false, "error": "choice '%s' is not available on this record" % choice_id}

	var ending_id := String(mapping[resolved_id])
	var endings: Dictionary = content.get("endings", {})
	if not endings.has(ending_id):
		return {"ok": false, "error": "ending '%s' is not authored" % ending_id}
	var ending: Dictionary = endings[ending_id]
	return {
		"ok": true,
		"id": ending_id,
		"choice": resolved_id,
		"title": String(ending.get("title", "END OF RUN")),
		"cards": (ending.get("cards", []) as Array).duplicate(),
		"is_good": bool(ending.get("is_good", false)),
		"canonical_count": canonical_count(pillars),
		"pillar_count": pillars.size(),
	}


func prompt() -> Dictionary:
	return content.get("prompt", {})


func _is_gated(choice_id: String) -> bool:
	for entry in content.get("choices", []):
		if String((entry as Dictionary).get("id", "")) == choice_id:
			return bool((entry as Dictionary).get("requires_all_canonical", false))
	return false


## Rejects content that could strand a player on a blank screen: an unmapped
## choice, an ending nobody wrote, or a run with no way to a good ending.
func _validate(data: Dictionary) -> Dictionary:
	var choices_raw: Variant = data.get("choices", null)
	if typeof(choices_raw) != TYPE_ARRAY or (choices_raw as Array).is_empty():
		return {"ok": false, "error": "endings need at least one choice"}
	var mapping: Variant = data.get("mapping", null)
	if typeof(mapping) != TYPE_DICTIONARY:
		return {"ok": false, "error": "endings need a choice-to-ending mapping"}
	var endings: Variant = data.get("endings", null)
	if typeof(endings) != TYPE_DICTIONARY or (endings as Dictionary).is_empty():
		return {"ok": false, "error": "endings need at least one authored ending"}

	var seen: Dictionary = {}
	var gated_count := 0
	for entry in choices_raw as Array:
		if typeof(entry) != TYPE_DICTIONARY:
			return {"ok": false, "error": "each choice must be an object"}
		var choice: Dictionary = entry
		var id := String(choice.get("id", ""))
		if id.is_empty():
			return {"ok": false, "error": "every choice needs an id"}
		if seen.has(id):
			return {"ok": false, "error": "duplicate choice id '%s'" % id}
		seen[id] = true
		if String(choice.get("label", "")).is_empty():
			return {"ok": false, "error": "choice '%s' needs a label" % id}
		if not (mapping as Dictionary).has(id):
			return {"ok": false, "error": "choice '%s' maps to no ending" % id}
		var ending_id := String((mapping as Dictionary)[id])
		if not (endings as Dictionary).has(ending_id):
			return {"ok": false, "error": "choice '%s' maps to unwritten ending '%s'" % [id, ending_id]}
		var ending: Dictionary = (endings as Dictionary)[ending_id]
		var cards: Variant = ending.get("cards", null)
		if typeof(cards) != TYPE_ARRAY or (cards as Array).is_empty():
			return {"ok": false, "error": "ending '%s' has nothing to say" % ending_id}
		if bool(choice.get("requires_all_canonical", false)):
			gated_count += 1

	var good := 0
	for ending_id in (endings as Dictionary).keys():
		if bool(((endings as Dictionary)[ending_id] as Dictionary).get("is_good", false)):
			good += 1
	if good != 1:
		return {"ok": false, "error": "there must be exactly one good ending, found %d" % good}
	if gated_count == 0:
		return {"ok": false, "error": "no choice requires a clean record, so nothing is earned"}
	return {"ok": true}
