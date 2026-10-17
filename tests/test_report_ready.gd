extends RefCounted

## The sound that says "you have enough to file" has to work in every chapter.
##
## should_emit_report_ready used to name Chapter 1's two report ids. In every
## later chapter both lookups failed, so the board-ready cue and its caption -
## the game's one signal that the case is complete - were permanently dead
## exactly where the cases got harder. Nothing else said so: the only way left
## to learn whether the board was sufficient was to fire the irreversible
## submit.
##
## This walks every registered chapter to a submittable board and demands the
## signal, and checks the board's own summary now counts each slot against its
## authored minimum on the way.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_ready_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()

	var checked := 0
	while true:
		var id := String(main.content.get("id", ""))
		_drain(main)

		# Every shift opens on routine weather. Chapter 2's start is the exact
		# staleness case: chapter 1 just escalated twice, and the state line
		# used to keep wearing its lockdown text into the new room.
		a.equals(
			(main.hud.get_node("StateLabel") as Label).text,
			"GREEN — ROUTINE",
			"%s: a new shift must not wear the last shift's escalation" % id
		)

		a.equals(
			main.should_emit_report_ready(),
			false,
			"%s: an empty board must not claim to be ready" % id
		)

		# Collect everything the shift offers, the way the chapter authors it.
		_work_the_shift(main, false)
		_drain(main)

		# The board's summary prices every slot against its authored minimum.
		main.board_ui._refresh()
		var summary: String = main.board_ui.get_node("PlacedLabel").text
		for slot in main.content.get("board", {}).get("slots", []):
			var slot_id := String((slot as Dictionary).get("id", "")).to_upper()
			var minimum := int((slot as Dictionary).get("minimum", 0))
			a.is_true(
				summary.contains("%s 0/%d" % [slot_id, minimum]),
				"%s: the board should show %s 0/%d before anything is placed" % [id, slot_id, minimum]
			)

		_fill_board(main)
		a.equals(
			main.should_emit_report_ready(),
			true,
			"%s: a sufficient board must raise the ready signal" % id
		)

		# A connection, once made, can be read back - the case as built, not a
		# count to be remembered.
		var allowed: Array = main.content.get("board", {}).get("allowed_relations", [])
		if not allowed.is_empty():
			var relation: Dictionary = allowed[0]
			a.equals(
				main.board.add_relation(
					String(relation.get("from", "")),
					String(relation.get("relation", "")),
					String(relation.get("to", ""))
				),
				true,
				"%s: the first authored relation should be placeable" % id
			)
			main.board_ui.focus_index = main.board_ui.slot_order.size()
			main.board_ui._refresh()
			var listing: String = (main.board_ui.get_node("EvidenceText") as Label).text
			a.is_true(
				listing.contains("ON THE BOARD:"),
				"%s: the relations focus should list what has been connected" % id
			)
			var verb := String(relation.get("relation", ""))
			a.is_true(
				listing.contains(main.board_ui.verb_words(verb)),
				"%s: the listed connection should be readable in words" % id
			)
			a.is_true(
				not verb.contains("_") or not listing.contains(verb),
				"%s: an authored verb id must not leak into the readout" % id
			)

		# The question the player is answering stands over both surfaces that
		# answer it - the board they arrange and the conclusion they sign.
		var question := String(main.content.get("central_question", ""))
		a.is_true(not question.is_empty(), "%s: the chapter should ask a question" % id)
		a.equals(
			(main.board_ui.get_node("Title") as Label).text,
			question,
			"%s: the case board should wear the chapter's question" % id
		)
		main.report_ui._refresh()
		a.is_true(
			(main.report_ui.get_node("HypothesisLabel") as Label).text.contains(question),
			"%s: the report panel should show the question above the conclusion" % id
		)

		checked += 1
		if not main.advance_to_next_chapter():
			break
		_drain(main)

	a.equals(
		checked,
		main.chapter_paths.size(),
		"Every registered chapter should have been driven to a ready board"
	)
	_cleanup(main)


## Place nodes until every slot meets its minimum - the generic version of what
## a player does, valid for chapters that do not exist yet.
func _fill_board(main) -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var accepts: Array = (slot as Dictionary).get("accepts", [])
		var minimum := int((slot as Dictionary).get("minimum", 0))
		# Only nodes backed by collected evidence whose clue names the slot
		# count toward its minimum (case_board_state.required_slots_filled),
		# so people and places are placed but never counted, and a clue goes
		# only where it says it belongs.
		var counted := 0
		for node in main.content.get("board", {}).get("nodes", []):
			if counted >= minimum:
				break
			var node_def: Dictionary = node
			if not accepts.has(String(node_def.get("type", ""))):
				continue
			var evidence_id := String(node_def.get("evidence_id", ""))
			if not evidence_id.is_empty() and not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			if main.board.place_node(slot_id, String(node_def.get("id", ""))):
				if not evidence_id.is_empty():
					counted += 1


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


## Work the shift the way the game allows it to be worked: keep taking the
## first action whose conditions are met. Blind iteration used to apply BOTH
## mutually exclusive optionals and overspend a budget no player can overspend,
## which made the checkpoint validator refuse states the game cannot produce.
func _work_the_shift(main, include_report := true) -> void:
	for _pass in 24:
		var moved := false
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
			# The free reads carry no forbids, so "conditions met" is forever
			# true of them - done is tracked by applied_interactions.
			if String(action.get("id", "")) in main.chapter.applied_interactions:
				continue
			if not include_report and String(action.get("id", "")) == "submit_report":
				continue
			if not main.interaction.conditions_met(action, main.chapter.flags):
				continue
			main.commit_interaction(InteractionResult.from_content(action))
			moved = true
			break
		if not moved:
			return
