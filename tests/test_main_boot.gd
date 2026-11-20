extends RefCounted

const MainScript := preload("res://scripts/app/main.gd")


func run(a) -> void:
	_test_main_scene_boots(a)
	_test_cancel_re_enables_player_controls(a)
	_test_free_text_dialogue_is_modal(a)


func _test_main_scene_boots(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for Main smoke")
	if tree == null:
		return

	var save_root := "user://saves_test_main_boot_%d" % Time.get_ticks_usec()
	var main = _boot_main_for_test(a, save_root)
	if main == null:
		return

	a.is_true(not main.content.is_empty(), "Main boot should load chapter content")
	a.equals(main.chapter.action_count, 0, "Fresh Main boot should start at action_count 0")
	a.is_true(main.get_node_or_null("Room") != null, "Main should include a Room container")
	a.is_true(
		main.get_node_or_null("Room").get_child_count() > 0,
		"Boot should spawn the chapter's room into the container"
	)
	a.is_true(main.player != null, "Boot should resolve the player from the spawned room")
	a.is_true(main.get_node_or_null("HUD") != null, "Main should include HUD")
	a.is_true(main.get_node_or_null("Panels/DialoguePanel") != null, "Main should include DialoguePanel")
	a.is_true(main.get_node_or_null("Panels/CaseBoard") != null, "Main should include CaseBoard")
	a.is_true(main.get_node_or_null("Panels/ReportPanel") != null, "Main should include ReportPanel")
	# The room camera zooms and moves the default canvas. A panel left in it
	# rode along - the dialogue drew at twice its size, off the screen's edge.
	for panel_name in ["DialoguePanel", "CaseBoard", "ReportPanel", "RecoveryNotice"]:
		var panel: Node = main.get_node_or_null("Panels/%s" % panel_name)
		a.is_true(
			panel != null and panel.get_parent() is CanvasLayer,
			"%s must draw on a CanvasLayer, out of the room camera's reach" % panel_name
		)
	a.is_true(
		FileAccess.file_exists("%s/chapter_start.json" % save_root),
		"Main boot should write chapter_start under injected save root"
	)

	_cleanup_main(main)


func _test_cancel_re_enables_player_controls(a) -> void:
	var save_root := "user://saves_test_main_cancel_controls_%d" % Time.get_ticks_usec()
	var main = _boot_main_for_test(a, save_root)
	if main == null:
		return

	a.is_true(main.player != null, "Main should resolve player for controls sync")
	a.is_true(main.dialogue != null, "Main should resolve dialogue for confirmation cancel")
	if main.player == null or main.dialogue == null:
		_cleanup_main(main)
		return

	if main.board_ui != null:
		main.board_ui.hide()
	if main.report_ui != null:
		main.report_ui.hide()

	main.dialogue.present_confirmation({
		"prompt": "Log the seal breach?",
		"confirmation": "Commit this action?",
	})
	main._sync_player_controls()
	a.equals(
		main.player.controls_enabled,
		false,
		"Awaiting confirmation should disable player controls"
	)
	a.equals(
		main.dialogue.awaiting_confirmation,
		true,
		"present_confirmation should set awaiting_confirmation"
	)

	# Capture awaiting flag at the moment cancelled fires (must already be cleared).
	var awaiting_at_emit: Array = []
	var on_cancelled := func() -> void:
		awaiting_at_emit.append(main.dialogue.awaiting_confirmation)
	main.dialogue.cancelled.connect(on_cancelled)

	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	main.dialogue._unhandled_input(cancel)

	a.equals(awaiting_at_emit.size(), 1, "Cancel input should emit cancelled once")
	a.equals(
		awaiting_at_emit[0] if not awaiting_at_emit.is_empty() else true,
		false,
		"cancelled should fire only after awaiting_confirmation is cleared"
	)
	a.equals(
		main.dialogue.awaiting_confirmation,
		false,
		"Cancel should clear awaiting_confirmation"
	)
	a.equals(
		main.player.controls_enabled,
		true,
		"Cancel should re-enable player controls when board/report are closed"
	)

	_cleanup_main(main)


func _test_free_text_dialogue_is_modal(a) -> void:
	var save_root := "user://saves_test_main_free_text_modal_%d" % Time.get_ticks_usec()
	var main = _boot_main_for_test(a, save_root)
	if main == null:
		return

	a.is_true(main.player != null, "Main should resolve player for free-text modal controls")
	a.is_true(main.dialogue != null, "Main should resolve dialogue for free-text modal")
	if main.player == null or main.dialogue == null:
		_cleanup_main(main)
		return

	if main.board_ui != null:
		main.board_ui.hide()
	if main.report_ui != null:
		main.report_ui.hide()

	# Boot presents briefing as free-text; controls must stay off until dismissed.
	a.equals(main.dialogue.visible, true, "Boot briefing should leave dialogue visible")
	a.equals(
		main.dialogue.awaiting_confirmation,
		false,
		"Boot briefing should be free-text (not confirmation)"
	)
	a.equals(
		main.player.controls_enabled,
		false,
		"Visible free-text dialogue should disable player controls"
	)
	a.equals(
		main._can_toggle_board(),
		false,
		"Visible free-text dialogue should block open_board"
	)

	var dismissed_count: Array = []
	var on_dismissed := func() -> void:
		dismissed_count.append(true)
	if main.dialogue.has_signal("dismissed"):
		main.dialogue.dismissed.connect(on_dismissed)

	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	# The line is still typing (no frames run here): the first press shows it
	# whole and keeps it up, the second moves on.
	main.dialogue._unhandled_input(accept)
	a.equals(dismissed_count.size(), 0, "A press mid-type should finish the line, not dismiss it")
	a.equals(main.dialogue.visible, true, "A press mid-type should leave the line up to be read")
	a.equals(
		main.dialogue.body_label.visible_characters,
		-1,
		"A press mid-type should reveal the whole line"
	)
	main.dialogue._unhandled_input(accept)

	a.equals(dismissed_count.size(), 1, "Free-text accept should emit dismissed once")
	# The briefing gone, the one rule follows on a page of its own (R4-08),
	# with the shift's own budget in it, then the room.
	a.equals(main.dialogue.visible, true, "The time rule's page follows the briefing")
	a.equals(String(main.dialogue.speaker_label.text), main.TIME_RULE_TITLE, "under its own title")
	var rule := String(main.dialogue.body_label.text)
	a.is_true(rule.contains("COMMIT"), "It names COMMIT (got '%s')" % rule)
	a.is_true(rule.contains("%d actions" % int(main.content.get("action_budget", 0))),
		"and the shift's action count, read from the content (got '%s')" % rule)
	a.is_true(rule.contains("the case board cost nothing") and not rule.contains("(B)"),
		"and the board as free work; its key is on the HUD when the report opens (batch 54; got '%s')" % rule)
	a.is_true(not rule.contains("{actions}"), "with no token left in it")
	# Painted as an instruction card (COMMIT in the cost ink, the free work in
	# the free ink), the words on screen are still exactly the rule, once.
	a.equals(main.dialogue.body_label.get_parsed_text(), rule, "The rule card shows its words once, in order")
	main.dialogue._unhandled_input(accept)
	main.dialogue._unhandled_input(accept)
	a.equals(dismissed_count.size(), 2, "and goes with the next accept")
	a.equals(main.dialogue.visible, false, "Free-text accept should hide dialogue")
	a.equals(
		main.dialogue.awaiting_confirmation,
		false,
		"Free-text dismiss should leave awaiting_confirmation false"
	)
	a.equals(
		main.player.controls_enabled,
		true,
		"Dismissing free-text should re-enable controls when board/report are closed"
	)

	# Present again and confirm interact stays gated while visible.
	main.dialogue.present("SHIFT LOG", "Free-text modal probe.")
	main._sync_player_controls()
	a.equals(main.player.controls_enabled, false, "present() free-text should disable controls")
	a.equals(main._can_toggle_board(), false, "present() free-text should block open_board")

	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	main.dialogue._unhandled_input(cancel)
	# The first ESC shows a line still typing whole, as ENTER does; it used to
	# throw it away unseen (QA, 21/10). The next one closes it.
	a.equals(main.dialogue.visible, true, "ESC on a typing line shows it whole first")
	main.dialogue._unhandled_input(cancel)
	a.equals(main.dialogue.visible, false, "Free-text cancel should hide dialogue")
	a.equals(
		main.player.controls_enabled,
		true,
		"Cancel dismiss should re-enable controls when board/report are closed"
	)

	_cleanup_main(main)


func _boot_main_for_test(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree for Main")
	if tree == null:
		return null

	var packed: PackedScene = load("res://scenes/main.tscn")
	a.is_true(packed != null, "scenes/main.tscn should load as PackedScene")
	if packed == null:
		return null

	var main = packed.instantiate()
	a.is_true(main != null, "Main scene should instantiate")
	if main == null:
		return null

	a.is_true(main is MainScript or main.get_script() == MainScript, "Main root should use main.gd")
	main.configure_for_test(save_root)
	tree.root.add_child(main)

	if main.content.is_empty():
		main.boot()

	# Every test below is about what happens once the shift has started. A real
	# player gets there by pressing ENTER on the title card, so do the same
	# rather than testing a state the game never actually presents.
	if main.title_screen != null and main.title_screen.visible:
		main._dismiss_title()

	return main


func _cleanup_main(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
