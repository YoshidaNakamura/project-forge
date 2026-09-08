extends RefCounted

## The one thing in this game that must never be wrong.
##
## Every chapter deliberately refuses to tell the player whether they were
## right. The whole design banks that refusal and pays it out here, once. If the
## resolver puts a run on the wrong ending, or on no ending, the game has spent
## forty minutes withholding an answer it then fails to give.
##
## So: every choice maps somewhere authored, the good ending is reachable only
## by having been right, and no reachable state falls through to nothing.

const EndingResolver := preload("res://scripts/core/ending_resolver.gd")


func run(a) -> void:
	var resolver = EndingResolver.new()
	var loaded: Dictionary = resolver.load_content()
	a.equals(loaded.get("ok", false), true, "content/endings.json should load: %s" % str(loaded.get("error", "")))
	if not loaded.get("ok", false):
		return

	_test_every_choice_lands_somewhere(a, resolver)
	_test_the_good_ending_has_to_be_earned(a, resolver)
	_test_a_partial_record_is_not_a_clean_one(a, resolver)
	_test_locked_choices_are_shown_not_hidden(a, resolver)
	_test_broken_content_is_refused(a)


func _perfect() -> Array:
	return [
		{"chapter_id": "cargo_seal_breach", "is_canonical": true},
		{"chapter_id": "hydroponics_second_growth", "is_canonical": true},
		{"chapter_id": "genetics_common_stock", "is_canonical": true},
	]


func _mixed() -> Array:
	return [
		{"chapter_id": "cargo_seal_breach", "is_canonical": true},
		{"chapter_id": "hydroponics_second_growth", "is_canonical": false},
		{"chapter_id": "genetics_common_stock", "is_canonical": true},
	]


func _test_every_choice_lands_somewhere(a, resolver) -> void:
	var perfect := _perfect()
	var seen_endings: Dictionary = {}
	for entry in resolver.choices(perfect):
		var choice: Dictionary = entry
		var id := String(choice["id"])
		var result: Dictionary = resolver.resolve(perfect, id)
		a.equals(
			result.get("ok", false),
			true,
			"'%s' on a clean record should reach an ending: %s" % [id, str(result.get("error", ""))]
		)
		if not result.get("ok", false):
			continue
		a.is_true(
			not (result.get("cards", []) as Array).is_empty(),
			"'%s' should end with something to read" % id
		)
		seen_endings[String(result["id"])] = true
	a.equals(
		seen_endings.size(),
		resolver.choices(perfect).size(),
		"Each choice should reach a distinct ending - two choices sharing one makes a choice a lie"
	)

	var unknown: Dictionary = resolver.resolve(perfect, "walk_away")
	a.equals(unknown.get("ok", false), false, "A choice nobody authored must not resolve")


func _test_the_good_ending_has_to_be_earned(a, resolver) -> void:
	var good_choice := ""
	for entry in resolver.choices(_perfect()):
		var result: Dictionary = resolver.resolve(_perfect(), String((entry as Dictionary)["id"]))
		if result.get("ok", false) and bool(result.get("is_good", false)):
			good_choice = String((entry as Dictionary)["id"])
	a.is_true(not good_choice.is_empty(), "Exactly one choice should reach the good ending")
	if good_choice.is_empty():
		return

	var on_a_flawed_record: Dictionary = resolver.resolve(_mixed(), good_choice)
	a.equals(
		on_a_flawed_record.get("ok", false),
		false,
		"The good ending must be closed to a player who got a conclusion wrong"
	)
	var on_no_record: Dictionary = resolver.resolve([], good_choice)
	a.equals(
		on_no_record.get("ok", false),
		false,
		"Filing nothing is not a clean record"
	)

	# And every other choice stays open on the same flawed record, or a player
	# who got one wrong would have no ending at all.
	var reachable := 0
	for entry in resolver.choices(_mixed()):
		if resolver.resolve(_mixed(), String((entry as Dictionary)["id"])).get("ok", false):
			reachable += 1
	a.is_true(reachable >= 3, "A flawed record should still reach the three bad endings")


func _test_a_partial_record_is_not_a_clean_one(a, resolver) -> void:
	a.equals(resolver.all_canonical(_perfect()), true, "Three right conclusions is a clean record")
	a.equals(resolver.all_canonical(_mixed()), false, "One wrong conclusion is not")
	a.equals(resolver.all_canonical([]), false, "No conclusions is not")
	a.equals(resolver.canonical_count(_mixed()), 2, "Counting should ignore the wrong one")
	# A pillar written before verdicts were recorded carries no flag at all.
	a.equals(
		resolver.all_canonical([{"chapter_id": "old_save"}]),
		false,
		"A save from before verdicts existed must not read as a clean record"
	)


func _test_locked_choices_are_shown_not_hidden(a, resolver) -> void:
	var offered: Array = resolver.choices(_mixed())
	var locked := 0
	for entry in offered:
		if bool((entry as Dictionary)["locked"]):
			locked += 1
	a.equals(locked, 1, "A flawed record should show exactly one door it cannot open")
	for entry in resolver.choices(_perfect()):
		a.equals(
			bool((entry as Dictionary)["locked"]),
			false,
			"A clean record should have nothing locked"
		)


func _test_broken_content_is_refused(a) -> void:
	# Content that would strand a player on a blank screen has to fail loudly at
	# load, not quietly at the last keypress of the run.
	var cases := [
		["no good ending", {"choices": [{"id": "a", "label": "A"}], "mapping": {"a": "x"},
			"endings": {"x": {"cards": ["..."], "is_good": false}}}],
		["choice mapped nowhere", {"choices": [{"id": "a", "label": "A"}], "mapping": {},
			"endings": {"x": {"cards": ["..."], "is_good": true}}}],
		["ending with nothing to say", {"choices": [{"id": "a", "label": "A"}], "mapping": {"a": "x"},
			"endings": {"x": {"cards": [], "is_good": true}}}],
		["nothing is earned", {"choices": [{"id": "a", "label": "A"}], "mapping": {"a": "x"},
			"endings": {"x": {"cards": ["..."], "is_good": true}}}],
	]
	for case in cases:
		var resolver = EndingResolver.new()
		var verdict: Dictionary = resolver._validate((case as Array)[1])
		a.equals(
			verdict.get("ok", false),
			false,
			"Content with %s should be refused at load" % str((case as Array)[0])
		)
