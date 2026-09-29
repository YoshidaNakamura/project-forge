extends RefCounted

## The last five minutes of the game, walked the way a player walks them.
##
## The resolver is tested on its own in test_ending_resolver.gd. This is the
## other half: that the run actually arrives there. Filing the last report has
## to lead to the conclusions the player filed, then to the one decision the
## game asks of them, then to an ending that holds - and a wrong turn anywhere
## in that chain leaves someone who just spent forty minutes staring at a room
## with nothing on screen.
##
## It is also the guard on the promise the design makes by withholding: no
## chapter says whether you were right, so if this sequence breaks, the game
## never says at all.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_a_flawed_record_reaches_a_bad_ending(a)
	_test_a_clean_record_unlocks_the_good_one(a)


func _test_a_flawed_record_reaches_a_bad_ending(a) -> void:
	var save_root := "user://saves_test_ending_bad_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	_reach_the_end(main, false)

	a.equals(main._run_complete, true, "Filing the last report should end the run")
	_dismiss_until_choice(main)
	a.is_true(main.final_choice != null, "Main should carry the final choice panel")
	if main.final_choice == null:
		_cleanup(main)
		return
	a.equals(main.final_choice.visible, true, "The run should end by asking the player to decide")
	a.equals(main._is_modal_ui_open(), true, "The player must not walk away from the decision")

	# On a record with a wrong conclusion in it, exactly one door is shut.
	var locked := 0
	for entry in main.final_choice.choices:
		if bool((entry as Dictionary).get("locked", false)):
			locked += 1
	a.equals(locked, 1, "A flawed record should show one choice it cannot take")

	# Taking the locked one must do nothing at all.
	main.final_choice.index = _index_of_locked(main.final_choice.choices)
	main.final_choice._unhandled_input(_accept())
	a.equals(
		main.final_choice.visible,
		true,
		"A locked choice must refuse rather than resolve to something"
	)
	a.equals(main._ending.is_empty(), true, "Refusing must not have chosen an ending")

	# An open one resolves and plays out.
	main.final_choice.index = _index_of_open(main.final_choice.choices)
	main.final_choice._unhandled_input(_accept())
	a.equals(main.final_choice.visible, false, "Committing should close the decision")
	a.equals(main._ending.is_empty(), false, "Committing should resolve an ending")
	a.equals(bool(main._ending.get("is_good", true)), false, "A flawed record cannot end well")
	a.equals(main.dialogue.visible, true, "The ending should start playing immediately")
	# A verdict stands alone (R2-09): nothing of the HUD behind a ceremony.
	a.equals(main.dialogue.is_ceremony(), true, "The ending plays as a ceremony")
	a.equals(main.hud.visible, false, "The HUD is hidden while a ceremony holds the screen")
	# The run is closed the moment it resolves (R3-02): nothing is left on disk
	# for the next launch to offer as CONTINUE.
	a.equals(
		String(main.saves.peek_chapter_id().get("chapter_id", "")),
		"",
		"An ending clears the checkpoint"
	)

	var restart_seen := _dismiss_until_restart(main)
	a.equals(restart_seen, true, "The ending must end by naming the way back to the start")
	_check_the_closing_card(a, main)
	# And it holds: dismissing again must not drop the player into a silent room.
	main.dialogue.dismiss()
	main._on_dialogue_dismissed()
	a.equals(main.dialogue.visible, true, "The last card of the run should hold, not vanish")
	var endings_before: int = main.progress.endings_seen().size()
	_shutdown(main)

	# The next launch: the front door offers no CONTINUE into a finished run,
	# does offer the replays the ending unlocked, and records nothing new.
	var second = _boot(a, save_root)
	if second == null:
		return
	a.equals(second.title_screen.visible, true, "A relaunch after an ending opens on the title")
	var labels: Array = []
	var replays := 0
	for entry in second.title_screen.entries:
		labels.append(String((entry as Dictionary).get("label", "")))
		if String((entry as Dictionary).get("action", "")) == "replay":
			replays += 1
	a.equals(
		labels.any(func(label: String) -> bool: return label.contains("CONTINUE")),
		false,
		"A finished run must not come back as CONTINUE (got %s)" % str(labels)
	)
	a.is_true(replays > 0, "The title offers the replays the ending unlocked")
	a.equals(second.progress.endings_seen().size(), endings_before, "Relaunching records no ending")
	_cleanup(second)


## The sign-off card (R3-02): titled for what it is, its ways out in the key
## row, and deaf to ENTER and ESC once its words are out - no re-present, no
## retype.
func _check_the_closing_card(a, main) -> void:
	a.equals(main.dialogue.speaker_label.text, main.SIGN_OFF_TITLE, "The sign-off has its own title")
	var keys := String(main.dialogue.ceremony_keys)
	a.is_true(keys.contains("replay"), "Its key row names the replay keys (got '%s')" % keys)
	a.equals(keys.contains("continue"), false, "and does not promise a continue that is not there")
	# Get the words out: a press ends the cover, the next the typing.
	main.dialogue._unhandled_input(_accept())
	main.dialogue._unhandled_input(_accept())
	a.equals(main.dialogue.body_label.visible_characters, -1, "The words are out")
	var ceremonies: Array = []
	main.dialogue.ceremony_started.connect(func() -> void: ceremonies.append(true))
	var dismissals: Array = []
	main.dialogue.dismissed.connect(func() -> void: dismissals.append(true))
	main.dialogue._unhandled_input(_accept())
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	main.dialogue._unhandled_input(cancel)
	a.equals(main.dialogue.body_label.visible_characters, -1, "ENTER does not retype the card")
	a.equals(ceremonies.size(), 0, "ENTER does not re-present it")
	a.equals(dismissals.size(), 0, "ENTER and ESC do not dismiss it")
	a.equals(main.dialogue.visible, true, "It holds")
	a.equals(main._sign_off_up, true, "and the run keys are live on it")


func _test_a_clean_record_unlocks_the_good_one(a) -> void:
	var main = _boot(a, "user://saves_test_ending_good_%d" % Time.get_ticks_usec())
	if main == null:
		return
	_reach_the_end(main, true)
	_dismiss_until_choice(main)
	if main.final_choice == null or not main.final_choice.visible:
		a.is_true(false, "A clean run should still reach the decision")
		_cleanup(main)
		return

	for entry in main.final_choice.choices:
		a.equals(
			bool((entry as Dictionary).get("locked", false)),
			false,
			"Nothing should be locked to a player who got every conclusion right"
		)

	var good_index := -1
	for i in main.final_choice.choices.size():
		var probe: Dictionary = main.endings.resolve(
			main.pillars, String((main.final_choice.choices[i] as Dictionary)["id"])
		)
		if probe.get("ok", false) and bool(probe.get("is_good", false)):
			good_index = i
	a.is_true(good_index >= 0, "A clean record should have a good ending available")
	if good_index < 0:
		_cleanup(main)
		return

	main.final_choice.index = good_index
	main.final_choice._unhandled_input(_accept())
	a.equals(bool(main._ending.get("is_good", false)), true, "The good ending should be reachable")
	a.equals(
		_dismiss_until_restart(main),
		true,
		"The good ending must also name the way back to the start"
	)
	_cleanup(main)


## Play every chapter to its end, filing the canonical conclusion or the wrong
## one, and stop on the card that closes the final shift.
func _reach_the_end(main, file_canonical: bool) -> void:
	main._dismiss_title()
	while true:
		_drain(main)
		_work_the_shift(main, false)
		main._record_pillar(_hypothesis(main, file_canonical))
		var report_action: Dictionary = main._find_interaction("submit_report")
		if not report_action.is_empty():
			main.commit_interaction(InteractionResult.from_content(report_action))
		if not main.advance_to_next_chapter():
			break
	# Walk out of the last shift the way a player does - one dismissal at a time -
	# until the run declares itself over or the decision is on screen.
	for _step in 16:
		if main._run_complete:
			return
		if main.final_choice != null and main.final_choice.visible:
			return
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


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


## The sign-off: the card whose key row names the way back to the start.
func _dismiss_until_restart(main) -> bool:
	for _step in 12:
		if main.dialogue.visible and main._sign_off_up \
				and String(main.dialogue.ceremony_keys).contains("new game"):
			return true
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return false


func _index_of_locked(choices: Array) -> int:
	for i in choices.size():
		if bool((choices[i] as Dictionary).get("locked", false)):
			return i
	return 0


func _index_of_open(choices: Array) -> int:
	for i in choices.size():
		if not bool((choices[i] as Dictionary).get("locked", false)):
			return i
	return 0


func _accept() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	return event


func _drain(main) -> void:
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			return
		if main.final_choice != null and main.final_choice.visible:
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
