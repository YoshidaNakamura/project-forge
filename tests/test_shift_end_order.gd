extends RefCounted

## The end of a shift comes in order (R4-03).
##
## On the default path the filing is the shift's sixth action, and every
## shift's lockdown is authored at action 6, so the filing itself trips it.
## Its NPC line was written for a shift still being worked: in shift 1 the
## player read REPORT FILED, then Mara's "Write what is on the deck.", then
## END OF SHIFT - advice to write a report already filed, and the same
## speaker twice running. A threshold the filing trips keeps its klaxon,
## caption and red, and queues no line.
##
## Walked through all three shifts the way the game files: the chain in
## order, the board at its minimum, the report's own request. Between the
## REPORT FILED card and END OF SHIFT there is nothing.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const FairPlay := preload("res://tests/test_story_fair_play.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_shift_end_order_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	var shifts := 0
	for _shift in 3:
		_drain_to_room(main)
		var id := String(main.content.get("id", ""))
		var chain: Array = FairPlay.chain_actions(main.content)
		chain.reverse()
		for action in chain:
			main.commit_interaction(InteractionResult.from_content(action))
			_drain_to_room(main)
		var canonical := _canonical(main)
		_fill_board(main, canonical)
		var lockdown := _threshold_at(main.content, int(main.chapter.action_count) + 1)
		a.is_true(not lockdown.is_empty(), "%s: the filing trips a threshold on the default path" % id)
		main._on_report_requested(canonical)
		a.equals(main.chapter.flags.has("report_submitted"), true, "%s: the filing is taken" % id)
		a.is_true(main.chapter.triggered_thresholds.has(String(lockdown.get("id", ""))),
			"%s: and it tripped %s" % [id, lockdown.get("id", "")])
		var cards: Array = [String(main.dialogue.speaker_label.text)]
		for _step in 6:
			if cards.back().begins_with("END OF SHIFT"):
				break
			main.dialogue.dismiss()
			main._on_dialogue_dismissed()
			cards.append(String(main.dialogue.speaker_label.text))
		a.equals(cards.size(), 2, "%s: REPORT FILED, then END OF SHIFT, nothing between (got %s)" % [id, str(cards)])
		a.is_true(String(cards[0]).begins_with("REPORT FILED"), "%s: the first card is REPORT FILED (got %s)" % [id, cards[0]])
		a.is_true(String(cards.back()).begins_with("END OF SHIFT"), "%s: the last is END OF SHIFT (got %s)" % [id, cards.back()])
		var npc_line := String(lockdown.get("npc_line", ""))
		var logged := false
		for line in main._transcript:
			if String((line as Dictionary).get("body", "")) == npc_line:
				logged = true
		a.equals(logged, false, "%s: the lockdown's line is not in the shift log either" % id)
		shifts += 1
		# Dismissing END OF SHIFT starts the next shift; the last one stops here.
		if main.next_chapter_path().is_empty():
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	a.equals(shifts, 3, "all three shifts were filed")
	_check_unfiled_lockdown_speaks(a)
	_cleanup(main)


## The other half: a lockdown that is NOT tripped by the filing still says its
## line (a side scene taken as action 6, the filing as action 7).
func _check_unfiled_lockdown_speaks(a) -> void:
	var main = _boot(a, "user://saves_test_shift_end_order_side_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain_to_room(main)
	var chain: Array = FairPlay.chain_actions(main.content)
	chain.reverse()
	for action in chain:
		main.commit_interaction(InteractionResult.from_content(action))
		_drain_to_room(main)
	var lockdown := _threshold_at(main.content, int(main.chapter.action_count) + 1)
	main.commit_interaction(InteractionResult.from_content(main._find_interaction("linger_mara")))
	main._present_next_queued()
	a.is_true(main.chapter.triggered_thresholds.has(String(lockdown.get("id", ""))), "A side scene at action 6 trips the lockdown")
	var heard := false
	for _step in 6:
		if main.dialogue.visible and String(main.dialogue.body_label.text) == String(lockdown.get("npc_line", "")):
			heard = true
			break
		if not main.dialogue.visible:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	a.equals(heard, true, "and its NPC line is still presented")
	_cleanup(main)


func _threshold_at(content: Dictionary, action: int) -> Dictionary:
	for entry in content.get("thresholds", []):
		if int((entry as Dictionary).get("at_action", -1)) == action:
			return entry
	return {}


func _canonical(main) -> String:
	for entry in main.content.get("reports", []):
		if bool((entry as Dictionary).get("is_canonical", false)):
			return String((entry as Dictionary).get("id", ""))
	return ""


## Each slot the conclusion needs, given only cards whose clue names it, to
## its minimum (test_board_slot_rule's way).
func _fill_board(main, report_id: String) -> void:
	var report: Dictionary = {}
	for entry in main.content.get("reports", []):
		if String((entry as Dictionary).get("id", "")) == report_id:
			report = entry
	var minimums := {}
	for slot in main.content.get("board", {}).get("slots", []):
		minimums[String((slot as Dictionary).get("id", ""))] = maxi(1, int((slot as Dictionary).get("minimum", 0)))
	for slot_value in report.get("required_slots", []):
		var slot_id := String(slot_value)
		var placed := 0
		for node in main.content.get("board", {}).get("nodes", []):
			if placed >= int(minimums.get(slot_id, 1)):
				break
			var evidence_id := String((node as Dictionary).get("evidence_id", ""))
			if evidence_id.is_empty() or not main.evidence.collected_ids().has(evidence_id):
				continue
			if not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			if main.board.place_node(slot_id, String((node as Dictionary).get("id", ""))):
				placed += 1


## Every card up and every line queued behind it, read and gone - the way a
## player's dismissals drain them. A commit made here presents no card of its
## own, so a queued threshold line would otherwise wait for the next one.
func _drain_to_room(main) -> void:
	for _step in 16:
		if main.dialogue != null and main.dialogue.visible:
			main.dialogue.dismiss()
			main._on_dialogue_dismissed()
		elif not main._present_next_queued():
			return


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
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
