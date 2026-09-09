extends RefCounted

## The second run is the game, so the way back has to be shorter than R.
##
## The design withholds correctness until the ending, and the good ending
## opens only to a record with every conclusion right. A player who reads the
## locked door's refusal knows THAT they were wrong somewhere - replay (spec
## section 15) is how they act on it without repaying forty minutes: go back
## to one shift, keep everything filed before it, refile it and what follows.
##
## The properties that must hold: nothing unlocks before a first ending;
## going back to shift N inherits exactly the verdicts of shifts before N;
## the replayed run can reach the ending the first run was refused; and the
## first run's ending stays on the record - going back must never erase
## having arrived.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var save_root := "user://saves_test_replay_%d" % Time.get_ticks_usec()

	# --- before any ending, the door does not exist -----------------------
	var first = _boot(a, save_root)
	if first == null:
		return
	a.equals(first.progress.replay_unlocked(), false, "Replay must not exist before an ending")
	first._unhandled_input(_digit_key(KEY_1))
	a.equals(
		first.progress.consume_replay_request().is_empty(),
		true,
		"A digit at the locked title must not write a replay request"
	)

	# --- a first run: wrong in shift two, bad ending ----------------------
	_play_run(a, first, "hydroponics_second_growth")
	_dismiss_until_choice(first)
	a.equals(first.final_choice.visible, true, "The first run should reach the decision")
	first.final_choice.index = _index_of_open(first.final_choice.choices)
	first.final_choice._unhandled_input(_accept())
	a.equals(first._ending.is_empty(), false, "The first run should resolve an ending")
	var first_ending := String(first._ending.get("id", ""))
	a.equals(first.progress.replay_unlocked(), true, "An ending should unlock replay")
	a.is_true(
		first.progress.endings_seen().has(first_ending),
		"The ending should be on the permanent record"
	)

	# The sign-off names the new way back.
	a.equals(
		_dismiss_until_text(first, first.REPLAY_PROMPT),
		true,
		"The sign-off should name the replay keys"
	)

	# --- ask, at the hold card, to go back to shift two -------------------
	first._unhandled_input(_digit_key(KEY_2))
	_shutdown(first)

	# --- the next boot honours the request --------------------------------
	var second = _boot(a, save_root)
	if second == null:
		return
	a.equals(
		String(second.content.get("id", "")),
		"hydroponics_second_growth",
		"Replay should boot straight into the requested shift"
	)
	a.equals(second.title_screen.visible, false, "Replay skips the front door")
	a.equals(second.dialogue.visible, true, "Replay opens on the shift's briefing")
	a.equals(second.pillars.size(), 1, "Only the shifts before the replayed one are inherited")
	if second.pillars.size() == 1:
		a.equals(
			String((second.pillars[0] as Dictionary).get("chapter_id", "")),
			"cargo_seal_breach",
			"The inherited conclusion is shift one's"
		)
		a.equals(
			bool((second.pillars[0] as Dictionary).get("is_canonical", false)),
			true,
			"The inherited verdict rides along"
		)
	a.equals(
		second.progress.consume_replay_request().is_empty(),
		true,
		"The request is spent in the taking - a later boot must not replay again"
	)

	# --- refile the wrong shift; the refused door opens -------------------
	_play_run(a, second, "")
	_dismiss_until_choice(second)
	a.equals(second.final_choice.visible, true, "The replayed run should reach the decision")
	for entry in second.final_choice.choices:
		a.equals(
			bool((entry as Dictionary).get("locked", false)),
			false,
			"A corrected record should have nothing locked"
		)
	var good_index := -1
	for index in second.final_choice.choices.size():
		var probe: Dictionary = second.endings.resolve(
			second.pillars, String((second.final_choice.choices[index] as Dictionary)["id"])
		)
		if probe.get("ok", false) and bool(probe.get("is_good", false)):
			good_index = index
	a.is_true(good_index >= 0, "The good ending should now be reachable")
	if good_index >= 0:
		second.final_choice.index = good_index
		second.final_choice._unhandled_input(_accept())
		a.equals(bool(second._ending.get("is_good", false)), true, "And it should resolve")

	var seen: Array = second.progress.endings_seen()
	a.is_true(seen.has(first_ending), "Going back never erases having arrived")
	a.is_true(seen.size() >= 2, "The record should now hold both endings")

	# --- and the digit map itself -----------------------------------------
	a.equals(second._replay_key_index(_digit_key(KEY_1)), 0, "1 names the first shift")
	a.equals(second._replay_key_index(_digit_key(KEY_3)), 2, "3 names the third shift")
	a.equals(
		second._replay_key_index(_digit_key(KEY_4)),
		-1,
		"A digit past the registered chapters names nothing"
	)

	second.progress.clear()
	_cleanup(second)


## Play every remaining chapter to its report. wrong_chapter_id files the
## non-canonical conclusion in that one chapter; everywhere else, canonical.
func _play_run(a, main, wrong_chapter_id: String) -> void:
	if main.title_screen != null and main.title_screen.visible:
		main._dismiss_title()
	while true:
		_drain(main)
		_work_the_shift(main, false)
		var id := String(main.content.get("id", ""))
		main._record_pillar(_hypothesis(main, id != wrong_chapter_id))
		var report_action: Dictionary = main._find_interaction("submit_report")
		if not report_action.is_empty():
			main.commit_interaction(InteractionResult.from_content(report_action))
		if not main.advance_to_next_chapter():
			break
	for _step in 16:
		if main._run_complete:
			return
		if main.final_choice != null and main.final_choice.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _work_the_shift(main, include_report := true) -> void:
	for _pass in 24:
		var moved := false
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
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


func _hypothesis(main, canonical: bool) -> String:
	var fallback := ""
	for entry in main.content.get("reports", []):
		var report: Dictionary = entry
		if bool(report.get("is_canonical", false)) == canonical:
			return String(report.get("id", ""))
		fallback = String(report.get("id", ""))
	return fallback


func _dismiss_until_choice(main) -> void:
	for _step in 12:
		if main.final_choice != null and main.final_choice.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _dismiss_until_text(main, needle: String) -> bool:
	for _step in 12:
		if main.dialogue.visible and main.dialogue.body_label.text.contains(needle):
			return true
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return false


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		if main.final_choice != null and main.final_choice.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


func _index_of_open(choices: Array) -> int:
	for index in choices.size():
		if not bool((choices[index] as Dictionary).get("locked", false)):
			return index
	return 0


func _digit_key(code: int) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	return key


func _accept() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	return event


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


## Drop the Main but keep every file - this is the tab closing.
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
