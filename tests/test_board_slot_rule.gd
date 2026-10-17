extends RefCounted

## The board counts a card only in a slot its clue names (R4 story pass, P7).
##
## A slot used to count any collected, report-valid card of a type it takes,
## so the countersign filled SEQUENCE and the board said the case held when
## the card said nothing about what happened first. The clue's authored
## `slots` now decide; the board's own "short" nudges the misplaced card.
## The rule is read off the evidence registry's definitions, never written
## into the saved record, so a checkpoint restores as it did.
##
## And because a slot now takes fewer cards, every report - true and false,
## in every chapter - must still be fillable at each slot's minimum from the
## clues the shift's chain hands every filer.

const ContentLoader := preload("res://scripts/content/content_loader.gd")
const ReportService := preload("res://scripts/report/report_service.gd")
const Story := preload("res://tests/story_lookup.gd")
const FairPlay := preload("res://tests/test_story_fair_play.gd")


func run(a) -> void:
	_test_misplaced_card(a)
	_test_widened_slots(a)
	var checked := 0
	for path in Story.chapter_paths():
		var loaded: Dictionary = ContentLoader.load_chapter(String(path))
		a.equals(loaded.get("ok", false), true, "%s should load" % path)
		if not loaded.get("ok", false):
			continue
		checked += _test_reports_fillable(a, loaded["value"])
	a.is_true(checked >= 8, "every report of every chapter was built (%d)" % checked)


func _chapter(path: String) -> Dictionary:
	var loaded: Dictionary = ContentLoader.load_chapter(path)
	return loaded["value"] if loaded.get("ok", false) else {}


func _test_misplaced_card(a) -> void:
	var chapter := _chapter("res://content/chapter_1.json")
	var board := CaseBoardState.new()
	board.configure(chapter["board"])
	var evidence := EvidenceRegistry.new()
	evidence.configure(chapter["clues"])
	evidence.apply_committed_event({"action_count": 5,
		"grant_clues": ["seal_marks", "manifest_override", "camera_2314", "command_access"]})

	a.equals(evidence.slots_for("manifest_override"), ["actor", "motive"], "The registry reads a clue's authored slots")
	a.equals(evidence.slots_for("crew_ledger"), [], "a clue that names none has none")
	a.equals(evidence.slots_for("no_such_clue"), [], "and an unknown clue none")
	a.equals(evidence.get_record("manifest_override").has("slots"), false,
		"The saved record carries no slots (the checkpoint compares records)")

	a.equals(board.place_node("sequence", "manifest_override"), true, "SEQUENCE takes the countersign by type")
	a.equals(board.valid_evidence_count("sequence", evidence), 0, "but does not count it")
	a.equals(board.place_node("sequence", "seal_marks"), true, "The seal pins beside it")
	a.equals(board.valid_evidence_count("sequence", evidence), 1, "and counts")
	a.equals(board.required_slots_filled(["sequence"], evidence), false, "SEQUENCE is still short of its two")
	a.equals(board.place_node("sequence", "time_2314"), true, "The 23:14 still joins them")
	a.equals(board.valid_evidence_count("sequence", evidence), 2, "two that name SEQUENCE count")
	a.equals(board.place_node("actor", "manifest_override"), true, "The countersign in ACTOR")
	a.equals(board.valid_evidence_count("actor", evidence), 1, "counts there, where its clue says it belongs")

	# Saved and restored, the same cards count the same way.
	var restored_evidence := EvidenceRegistry.new()
	restored_evidence.configure(chapter["clues"])
	restored_evidence.restore(evidence.snapshot())
	a.equals(restored_evidence.collected_ids(), evidence.collected_ids(), "The evidence restores whole")
	var restored_board := CaseBoardState.new()
	restored_board.configure(chapter["board"])
	restored_board.restore(board.snapshot())
	a.equals(restored_board.valid_evidence_count("sequence", restored_evidence), 2, "and SEQUENCE counts two again")


## Two cards the fairness table places where their clue did not name the slot
## (R4-04): Holm's count answers shift 3's MECHANISM, "What keeps the split
## standing?", and the bypass collar's fabricator stamp answers shift 2's
## DESIGN, "What shows this was intended?". Adding a slot only widens what
## counts.
func _test_widened_slots(a) -> void:
	for pair in [["res://content/chapter_3.json", "holm_taxonomy", "absence", "mechanism"],
			["res://content/chapter_2.json", "dosing_bypass", "bypass", "design"]]:
		var chapter := _chapter(String(pair[0]))
		var board := CaseBoardState.new()
		board.configure(chapter["board"])
		var evidence := EvidenceRegistry.new()
		evidence.configure(chapter["clues"])
		evidence.apply_committed_event({"action_count": 5, "grant_clues": [pair[1]]})
		a.is_true(evidence.slots_for(String(pair[1])).has(pair[3]), "%s names %s" % [pair[1], pair[3]])
		a.equals(board.place_node(String(pair[3]), String(pair[2])), true, "%s pins to %s" % [pair[2], pair[3]])
		a.equals(board.valid_evidence_count(String(pair[3]), evidence), 1, "and counts there")


## Every report of `chapter`, built from the chain's clues at each slot's
## minimum (each slot given only cards whose clue names it), files.
func _test_reports_fillable(a, chapter: Dictionary) -> int:
	var id := String(chapter.get("id", ""))
	var granted: Array = []
	for action in FairPlay.chain_actions(chapter):
		granted.append_array((action as Dictionary).get("grant_clues", []))
	var minimums := {}
	for slot in chapter.get("board", {}).get("slots", []):
		minimums[String((slot as Dictionary).get("id", ""))] = maxi(1, int((slot as Dictionary).get("minimum", 0)))
	var built := 0
	for entry in chapter.get("reports", []):
		var report: Dictionary = entry
		var report_id := String(report.get("id", ""))
		var board := CaseBoardState.new()
		board.configure(chapter["board"])
		var evidence := EvidenceRegistry.new()
		evidence.configure(chapter["clues"])
		evidence.apply_committed_event({"action_count": 5, "grant_clues": granted})
		for clue_id in report.get("required_clues", []):
			a.is_true(granted.has(clue_id), "%s: %s needs %s, which the chain grants" % [id, report_id, clue_id])
		for slot_value in report.get("required_slots", []):
			var slot_id := String(slot_value)
			var placed := 0
			for node in chapter.get("board", {}).get("nodes", []):
				if placed >= int(minimums.get(slot_id, 1)):
					break
				var evidence_id := String((node as Dictionary).get("evidence_id", ""))
				if evidence_id.is_empty() or not granted.has(evidence_id):
					continue
				if not evidence.slots_for(evidence_id).has(slot_id):
					continue
				if board.place_node(slot_id, String((node as Dictionary).get("id", ""))):
					placed += 1
			a.equals(board.valid_evidence_count(slot_id, evidence), int(minimums.get(slot_id, 1)),
				"%s: %s's %s fills to its minimum with cards that name it" % [id, report_id, slot_id])
		var service := ReportService.new()
		service.configure(chapter["reports"])
		var verdict: Dictionary = service.can_submit(report_id, board, evidence)
		a.equals(verdict.get("ok", false), true, "%s: %s files from the chain's clues (%s)" % [id, report_id, verdict.get("error", "")])
		built += 1
	return built
