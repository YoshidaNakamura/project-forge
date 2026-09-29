extends RefCounted

## Closing the tab between shifts must not send you back a shift.
##
## For a browser game, the natural place to stop is the moment a shift ends -
## you file the report, you read the closing card, you close the tab. That is
## the one instant where the game had moved on to the next chapter but the live
## checkpoint still named the last one, because advancing wrote only the
## chapter-start copy. Resuming reads the live checkpoint first, so the player
## came back to the shift they had already finished, with every action spent and
## nothing left to do in it.
##
## Recoverable, but only by sitting through the closing card of a chapter they
## had already closed - and it looked exactly like losing progress.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var save_root := "user://saves_test_boundary_%d" % Time.get_ticks_usec()

	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	var first_id := String(main.content.get("id", ""))

	# Work the whole shift, in the order it is authored.
	_work_the_shift(main)
	a.equals(
		main.chapter.is_prototype_complete(),
		true,
		"Committing every action should finish the chapter"
	)

	a.equals(main.advance_to_next_chapter(), true, "There should be a next chapter to advance into")
	var second_id := String(main.content.get("id", ""))
	a.is_true(second_id != first_id, "Advancing should land on a different chapter")

	# Close the tab: drop this Main entirely, keep only what is on disk.
	_shutdown(main)

	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	a.equals(
		String(relaunched.content.get("id", "")),
		second_id,
		"Relaunching should resume the shift the player had reached, not the one they finished"
	)
	a.equals(
		relaunched.chapter.action_count,
		0,
		"The resumed shift should start unspent"
	)
	a.equals(
		relaunched.chapter.is_prototype_complete(),
		false,
		"The resumed shift should have work left in it"
	)
	a.equals(
		relaunched._resume_label().is_empty(),
		false,
		"The title card should offer to continue into it"
	)
	_cleanup(relaunched)
	_test_a_finished_shift_resumes_on_its_closing_card(a)


## Closing the tab on the closing card itself: the shift is complete and saved
## so. CONTINUE must not replay the shift's title card and briefing over a
## shift with nothing left in it (R3-02); it opens on the closing card.
func _test_a_finished_shift_resumes_on_its_closing_card(a) -> void:
	var save_root := "user://saves_test_boundary_closed_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	var first_id := String(main.content.get("id", ""))
	_work_the_shift(main)
	a.equals(main.chapter.is_prototype_complete(), true, "The shift is worked to its end")
	_shutdown(main)

	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	a.equals(relaunched._had_save_at_boot, true, "The relaunch finds the record")
	relaunched._dismiss_title()
	var closing: Dictionary = relaunched.content.get("chapter_end", {})
	a.equals(relaunched.dialogue.visible, true, "CONTINUE opens on a card")
	a.equals(
		relaunched.dialogue.speaker_label.text,
		String(closing.get("title", "END OF SHIFT")),
		"...the closing card, not the briefing"
	)
	a.equals(relaunched._chapter_end_shown, true, "and the game knows it has shown it")
	relaunched.dialogue.dismiss()
	relaunched._on_dialogue_dismissed()
	a.is_true(
		String(relaunched.content.get("id", "")) != first_id,
		"Dismissing it moves on to the next shift"
	)
	_cleanup(relaunched)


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


## Leaves the save files exactly as they are, which is the point.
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
	_shutdown(main)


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
