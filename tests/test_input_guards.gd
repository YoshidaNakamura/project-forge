extends RefCounted

## The keys that must not fire on the wrong screen (studio review round 3,
## R3-02).
##
## Four ways a run used to be spent or wiped by one press: ALT+ENTER, the
## coded full-screen key, read as ENTER by whatever panel was up; a pad's A,
## which is both interact and confirm, mashed through a line and into the
## commit plate behind it; E, which opened a conversation and then did nothing
## in it; and the final choice, a layer over the whole screen that let R, SELECT
## and the digits fall through to Main, where they restart and replay.

const PlayerControllerScript := preload("res://scripts/player/player_controller.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	_test_alt_enter_is_the_display_key_everywhere(a)
	_test_a_pad_waits_at_a_commit_plate(a)
	_test_interact_dismisses_only_plain_lines(a)
	_test_interact_waits_after_the_controls_return(a)
	_test_the_decision_owns_every_key(a)
	_test_the_board_stays_shut_under_the_decision(a)
	_test_the_display_keys_work_through_the_pause(a)
	_test_the_sign_off_reads_the_keypad(a)


## ALT+ENTER with a commit plate up: the window changes, the shift does not.
## Sent in the order the window sends it: Main's _input, then - as if it had
## not been handled there - the plate's _unhandled_input and Main's. (The
## harness has no live viewport to push through: its nodes stand outside the
## tree, so the chain is walked by hand, and each link has to hold alone.)
func _test_alt_enter_is_the_display_key_everywhere(a) -> void:
	var main = _boot(a, "user://saves_test_guards_alt_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	main.player.interaction_requested.emit("seal_c17")
	a.equals(main.dialogue.awaiting_confirmation, true, "The seal should ask before spending")
	main.dialogue._finish_reveal()
	var before: int = main.chapter.action_count
	var was_full: bool = main.settings.fullscreen()

	var alt_enter := InputEventKey.new()
	alt_enter.keycode = KEY_ENTER
	alt_enter.alt_pressed = true
	alt_enter.pressed = true
	_send(main, alt_enter)
	a.equals(main.chapter.action_count, before, "ALT+ENTER at a commit plate spends nothing")
	a.equals(main.dialogue.awaiting_confirmation, true, "and leaves the question standing")
	a.equals(main.settings.fullscreen(), not was_full, "it is the full-screen key")

	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	_send(main, f11)
	a.equals(main.settings.fullscreen(), was_full, "F11 toggles it back")
	a.equals(main.chapter.action_count, before, "and spends nothing either")

	# The panel's own matching is exact too: handed ALT+ENTER directly, it
	# still confirms nothing.
	main.dialogue._unhandled_input(alt_enter)
	a.equals(main.chapter.action_count, before, "The plate does not read ALT+ENTER as ENTER")
	a.equals(main.dialogue.awaiting_confirmation, true, "and keeps asking")
	# A plain accept (sent by code, so the open guard lets it through) commits.
	main.dialogue._unhandled_input(_accept())
	a.equals(main.chapter.action_count, before + 1, "ENTER itself still commits")
	_cleanup(main)


## Pad A is interact and confirm at once. The plate takes no A (and no ENTER)
## in its first moments; code-sent actions, the tests' way in, are not keys.
func _test_a_pad_waits_at_a_commit_plate(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var confirmed: Array = []
	panel.confirmed.connect(func() -> void: confirmed.append(true))
	var plate := {"prompt": "Log it?", "confirmation": "COMMIT - TIME ADVANCES", "spent": 0, "budget": 7}

	panel.present_confirmation(plate)
	panel._finish_reveal()
	panel._unhandled_input(_pad_button(JOY_BUTTON_A))
	a.equals(confirmed.size(), 0, "A within %d ms of the plate opening commits nothing" % panel.OPEN_GUARD_MS)
	a.equals(panel.awaiting_confirmation, true, "and the question stays up")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	panel._unhandled_input(enter)
	a.equals(confirmed.size(), 0, "Neither does a real ENTER")
	panel._unhandled_input(_accept())
	a.equals(confirmed.size(), 1, "A code-sent accept is not a key and goes through")

	# Once the guard has passed, A commits like ENTER.
	panel.present_confirmation(plate)
	panel._finish_reveal()
	panel._opened_msec = Time.get_ticks_msec() - panel.OPEN_GUARD_MS - 1
	panel._unhandled_input(_pad_button(JOY_BUTTON_A))
	a.equals(confirmed.size(), 2, "After the guard, A confirms")
	tree.root.remove_child(panel)
	panel.free()


## E moves a conversation on. It never commits a plate and never touches a
## ceremony - those are ENTER's alone.
func _test_interact_dismisses_only_plain_lines(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var dismissed: Array = []
	var confirmed: Array = []
	panel.dismissed.connect(func() -> void: dismissed.append(true))
	panel.confirmed.connect(func() -> void: confirmed.append(true))

	panel.present("MARA", "You are not supposed to be down here.")
	panel._unhandled_input(_interact_key())
	a.equals(dismissed.size(), 0, "E mid-type shows the whole line first")
	a.equals(panel.body_label.visible_characters, -1, "...all of it")
	panel._unhandled_input(_interact_key())
	a.equals(dismissed.size(), 1, "E again moves the conversation on")
	a.equals(panel.visible, false, "and the line is down")

	panel.present_confirmation({"prompt": "Log it?", "confirmation": "COMMIT - TIME ADVANCES"})
	panel._finish_reveal()
	panel._opened_msec = -100000
	panel._unhandled_input(_interact_key())
	a.equals(confirmed.size(), 0, "E never commits a plate")
	a.equals(panel.awaiting_confirmation, true, "which keeps asking")
	panel.dismiss()

	panel.present_ceremony("END OF SHIFT ONE", "Your report is filed.", UiPalette.HEAD)
	panel._unhandled_input(_interact_key())
	panel._unhandled_input(_interact_key())
	a.equals(dismissed.size(), 1, "E never dismisses a ceremony")
	a.equals(panel.visible, true, "which holds the screen")
	tree.root.remove_child(panel)
	panel.free()


## The E that closed a panel must not be the E that opens the next thing: the
## player ignores interact for a moment after its controls come back. Actions
## sent by code (the tests, the certs) are not keys.
func _test_interact_waits_after_the_controls_return(a) -> void:
	var player = PlayerControllerScript.new()
	player.nearby_targets.append("seal_c17")
	var emitted: Array = []
	player.interaction_requested.connect(func(target_id: String) -> void: emitted.append(target_id))
	player.controls_enabled = false
	player.controls_enabled = true
	player._unhandled_input(_interact_key())
	a.equals(emitted, [], "E right after the controls return is the press that freed them")
	var interact := InputEventAction.new()
	interact.action = "interact"
	interact.pressed = true
	player._unhandled_input(interact)
	a.equals(emitted, ["seal_c17"], "A code-sent interact is not a key")
	player._controls_back_msec = Time.get_ticks_msec() - player.INTERACT_GUARD_MS - 1
	player._unhandled_input(_interact_key())
	a.equals(emitted, ["seal_c17", "seal_c17"], "After the guard, E acts")
	player.free()


## While the decision is up, no key or button reaches anything under it; the
## digits pick the card they number; ENTER still commits.
func _test_the_decision_owns_every_key(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var choice = (load("res://scenes/ui/final_choice.tscn") as PackedScene).instantiate()
	tree.root.add_child(choice)
	var committed: Array = []
	choice.choice_committed.connect(func(id: String) -> void: committed.append(id))
	choice.configure({"title": "T", "body": "b"}, [
		{"id": "one", "label": "One", "detail": ""},
		{"id": "two", "label": "Two", "detail": ""},
		{"id": "three", "label": "Three", "detail": "", "locked": true},
	])
	choice.open()
	for code in [KEY_R, KEY_L, KEY_B, KEY_ESCAPE, KEY_5, KEY_Q]:
		a.is_true(choice.take(_key(code)), "The decision swallows key %d" % code)
	for button in [JOY_BUTTON_BACK, JOY_BUTTON_Y, JOY_BUTTON_X, JOY_BUTTON_START]:
		a.is_true(choice.take(_pad_button(button)), "The decision swallows pad button %d" % button)
	var release := _key(KEY_R)
	release.pressed = false
	a.equals(choice.take(release), false, "A key coming up is nobody's")
	a.equals(choice.visible, true, "and stays up through all of it")
	a.equals(committed, [], "and none of it commits")

	a.is_true(choice.take(_key(KEY_2)), "2 is taken")
	a.equals(choice.index, 1, "and picks the second card")
	choice.take(_key(KEY_KP_3))
	a.equals(choice.index, 2, "keypad 3 picks the third")
	a.is_true(choice.take(_key(KEY_4)), "A digit past the cards is still swallowed")
	a.equals(choice.index, 2, "and picks nothing")
	choice.take(_key(KEY_1))
	a.equals(choice.index, 0, "1 picks the first")
	choice._unhandled_input(_accept())
	a.equals(committed, ["one"], "ENTER still commits the picked card")
	a.equals(choice.take(_key(KEY_R)), false, "Closed, the decision takes nothing")
	tree.root.remove_child(choice)
	choice.free()


## B opens the board only over the room. With the decision up it opens
## nothing, and whatever board was open goes down when the decision arrives.
func _test_the_board_stays_shut_under_the_decision(a) -> void:
	var main = _boot(a, "user://saves_test_guards_board_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	main.board_ui.show()
	a.equals(main._can_toggle_board(), true, "B closes an open board")
	main._offer_final_choice()
	a.equals(main.final_choice.visible, true, "The decision opens")
	a.equals(main.board_ui.visible, false, "and the board goes down under it")
	a.equals(main._can_toggle_board(), false, "B opens nothing over the decision")
	var open_board := InputEventAction.new()
	open_board.action = "open_board"
	open_board.pressed = true
	main._unhandled_input(open_board)
	a.equals(main.board_ui.visible, false, "not even through Main")
	main.final_choice.close()
	main.shift_log.configure("", [], {})
	main.shift_log.open()
	a.equals(main._can_toggle_board(), false, "nor over the shift log")
	main.shift_log.close()
	a.equals(main._can_toggle_board(), true, "Over the room it opens")
	_cleanup(main)


## F11 with the pause menu up: Main is pausable and stops with the world, so
## the key is taken by a child that does not (Main.DisplayKeys). The harness
## has no live tree to pause, so what is checked is what the engine reads: the
## child's process mode, Main's own, and that the child alone handles the key.
func _test_the_display_keys_work_through_the_pause(a) -> void:
	var main = _boot(a, "user://saves_test_guards_pause_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	main._unhandled_input(escape)
	a.equals(main._paused, true, "ESC in the room opens the pause menu")
	a.is_true(main._display_keys != null, "Main carries a display-key child")
	if main._display_keys == null:
		_cleanup(main)
		return
	a.equals(main._display_keys.process_mode, Node.PROCESS_MODE_ALWAYS, "which processes through the pause")
	a.equals(main.process_mode, Node.PROCESS_MODE_INHERIT, "while Main itself stops with the world")
	a.equals(main._display_keys.get_parent(), main, "and hangs under Main")
	var own: Array[String] = []
	for method in (main.get_script() as Script).get_script_method_list():
		own.append(String(method.get("name", "")))
	a.equals(own.has("_input"), false, "Main has no _input of its own to double the toggle")
	var was_full: bool = main.settings.fullscreen()
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	main._display_keys._input(f11)
	a.equals(main.settings.fullscreen(), not was_full, "F11 changes the window while the game is paused")
	a.equals(main.pause_menu.visible, true, "and the menu stays up")
	var alt_enter := InputEventKey.new()
	alt_enter.keycode = KEY_ENTER
	alt_enter.alt_pressed = true
	alt_enter.pressed = true
	main._display_keys._input(alt_enter)
	a.equals(main.settings.fullscreen(), was_full, "ALT+ENTER toggles it back")
	main.pause_menu._unhandled_input(alt_enter)
	a.equals(main.pause_menu.visible, true, "and the menu does not read it as ENTER")
	a.equals(main._paused, true, "or resume on it")
	main.pause_menu.close()
	main._set_paused(false)
	_cleanup(main)


## The sign-off's replay digits: the keypad's count too, like the decision's
## cards, and a digit past the registered shifts names nothing.
func _test_the_sign_off_reads_the_keypad(a) -> void:
	var main = _boot(a, "user://saves_test_guards_keypad_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var shifts: int = main.chapter_paths.size()
	a.is_true(shifts >= 2, "Chapters should be registered")
	a.equals(main._replay_key_index(_key(KEY_2)), 1, "2 on the top row names shift two")
	a.equals(main._replay_key_index(_key(KEY_KP_2)), 1, "and so does 2 on the keypad")
	a.equals(main._replay_key_index(_key(KEY_KP_1)), 0, "keypad 1 names shift one")
	a.equals(main._replay_key_index(_key(KEY_1 + shifts)), -1, "a digit past the shifts names nothing")
	a.equals(main._replay_key_index(_key(KEY_KP_1 + shifts)), -1, "on the keypad too")
	a.equals(main._replay_key_index(_key(KEY_R)), -1, "R is not a digit")
	var release := _key(KEY_KP_2)
	release.pressed = false
	a.equals(main._replay_key_index(release), -1, "a key coming up names nothing")
	_cleanup(main)


## The window's order: _input first - Main's display-key child - and only
## what that leaves goes on to the panels' _unhandled_input (the dialogue's,
## here) and then Main's. The panels mark nothing observable outside a live
## viewport, so every link is given the event: each must hold on its own.
func _send(main, event: InputEvent) -> void:
	main._display_keys._input(event)
	if main.dialogue != null and main.dialogue.visible:
		main.dialogue._unhandled_input(event)
	main._unhandled_input(event)


func _key(code: int) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	return key


## E as the keyboard sends it: the interact action is bound to the physical key.
func _interact_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.physical_keycode = KEY_E
	key.pressed = true
	return key


func _pad_button(index: int) -> InputEventJoypadButton:
	var button := InputEventJoypadButton.new()
	button.button_index = index
	button.pressed = true
	button.pressure = 1.0
	return button


func _accept() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	return event


func _drain(main) -> void:
	for _step in 10:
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
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
