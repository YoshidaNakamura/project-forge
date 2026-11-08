extends RefCounted

## Every checkpoint of shift one comes back whole (build 69; oss study 10,
## ink: every test runs a second time after the story state goes out to JSON
## and back; study 08, Mindustry: saves of old versions are loaded in tests).
##
## The save and resume tests check one case each - CONTINUE, a damaged
## record, the stand. This plays shift one action by action, and after each
## committed action - with what it found pinned on the case board, and one
## pin refused - closes the game and launches it again: what CONTINUE brings
## back must be what was there - the actions spent, the flags, the duties,
## the thresholds, the evidence, the board, the refused pins, the shift log
## and where the player stood. A field the save forgets shows up here as a
## difference after one round trip. The report and the filed pillars stay
## empty in shift one before filing; filing and the next shift are the
## chapter tests' (test_chapter_boundary_resume).

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]
const COMPARED := ["chapter", "evidence", "board", "report", "pillars", "transcript", "refused_pins", "player_at"]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var save_root := "user://saves_test_round_trip_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	var trips := 0
	for _step in 12:
		if not _commit_next_action(main):
			break
		_read_every_line(main)
		_pin_what_was_found(main)
		if trips == 1:
			main._on_pin_refused()
		# Somewhere on the floor, as a player would be.
		main.player.position = Vector2(200 + 20 * trips, 300)
		main.saves.save_stable(main.make_snapshot())
		var before: Dictionary = main.make_snapshot()
		_shutdown(main)
		main = _boot(a, save_root)
		if main == null:
			return
		main._dismiss_title()
		_read_every_line(main)
		var after: Dictionary = main.make_snapshot()
		trips += 1
		for key in COMPARED:
			a.equals(JSON.stringify(after.get(key)), JSON.stringify(before.get(key)),
				"Round trip %d (%d actions): '%s' comes back as it was" % [trips, int(before["chapter"]["action_count"]), key])
	a.is_true(trips >= 5, "Shift one was played through several checkpoints (%d)" % trips)
	var placed: Dictionary = main.make_snapshot().get("board", {}).get("placements", {})
	a.is_true(not placed.is_empty(), "The board carried pins through the round trips")
	a.equals(int(main.make_snapshot().get("refused_pins", 0)), 1, "...and the refused pin")
	_cleanup(main)


## The first action the shift allows that spends time and has not been
## taken, committed as the game commits it. The report is left unfiled.
func _commit_next_action(main) -> bool:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		var id := String(action.get("id", ""))
		if id == "submit_report" or id in main.chapter.applied_interactions:
			continue
		if not bool(action.get("advances_time", false)):
			continue
		if not main.interaction.conditions_met(action, main.chapter.flags):
			continue
		main.commit_interaction(InteractionResult.from_content(action))
		return true
	return false


## Each find pinned to a slot the board offers it, as a player would.
func _pin_what_was_found(main) -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var accepts: Array = (slot as Dictionary).get("accepts", [])
		for node in main.content.get("board", {}).get("nodes", []):
			var node_def: Dictionary = node
			var evidence_id := String(node_def.get("evidence_id", ""))
			if evidence_id.is_empty() or not accepts.has(String(node_def.get("type", ""))):
				continue
			if not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			var node_id := String(node_def.get("id", ""))
			if not main.board.is_placed(slot_id, node_id):
				main.board.place_node(slot_id, node_id)


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _read_every_line(main) -> void:
	for _i in 16:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _shutdown(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	_shutdown(main)
