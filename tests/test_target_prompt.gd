extends RefCounted

## The briefing's one promise about the interface, kept.
##
## Every chapter opens by telling the player that a pulsing bracket and the
## label COMMIT — TIME ADVANCES mark the actions that move the shift forward.
## For three shipped chapters that sentence described nothing: there was no
## bracket, no label, and pressing E at the wrong moment was answered with
## silence. This test pins the promise to the build.
##
## The states matter more than the pixels. An available action must say what it
## costs BEFORE the keypress; a target that is not ready must say "not yet"
## rather than nothing; a finished one must say so. And the duty panel must
## answer "what does the shift want from me" without the player opening a thing.

const TargetMarker := preload("res://scripts/presentation/target_marker.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_prompt_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()

	# While the briefing is up, E does nothing - so the hint must claim nothing.
	main.player.focus_changed.emit("seal_c17")
	a.equals(
		main.hud.target_hint.text,
		"",
		"No hint may show while a card is in front of the player"
	)
	_drain(main)

	# The duty panel knows the shift before anything is done.
	a.is_true(
		main.hud.duty_label.text.contains("[ ] Verify seal C-17"),
		"The duty panel should list the shift's work, unticked"
	)

	# An available advancing action: the promised bracket, pulsing, priced.
	main.player.focus_changed.emit("seal_c17")
	a.is_true(
		main.hud.target_hint.text.contains("TIME ADVANCES"),
		"An action that costs the shift must say so before the keypress"
	)
	a.is_true(
		main._target_marker != null and is_instance_valid(main._target_marker),
		"The room should carry the promised bracket at all"
	)
	if main._target_marker == null:
		_cleanup(main)
		return
	a.equals(main._target_marker.visible, true, "The promised bracket should exist")
	a.equals(
		main._target_marker.mode,
		TargetMarker.Mode.COMMIT,
		"An advancing action gets the commit bracket"
	)
	_test_bracket_frames_the_fitting(a, main)

	# A target whose requirements are not met yet: "not yet", not silence.
	main.player.focus_changed.emit("cargo_terminal")
	a.is_true(
		main.hud.target_hint.text.contains("NOT YET"),
		"A blocked target must say to come back, not stay silent"
	)
	a.equals(
		main._target_marker.mode,
		TargetMarker.Mode.LOCKED,
		"A blocked target gets the locked bracket"
	)

	# Commit the seal through the real path - request, confirm on the panel.
	main.player.interaction_requested.emit("seal_c17")
	a.equals(main.dialogue.awaiting_confirmation, true, "The seal should ask before spending")
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	_drain(main)

	a.is_true(
		main.hud.duty_label.text.contains("[x] Verify seal C-17"),
		"A completed duty should tick off on the panel"
	)

	# The same target afterwards: done means done.
	main.player.focus_changed.emit("seal_c17")
	a.is_true(
		main.hud.target_hint.text.contains("ALREADY LOGGED"),
		"A spent target must say it is finished"
	)
	a.equals(
		main._target_marker.mode,
		TargetMarker.Mode.SPENT,
		"A spent target gets the quiet bracket"
	)

	# A chain action's prompt and tab name no choice.
	main.player.focus_changed.emit("seal_c17")
	a.is_true(not main.hud.target_hint.text.contains("ONE OF TWO"), "A chain action is not ONE OF TWO")
	# Shift 1's free read: the green lamp by the seal (R4-07), cheap and
	# looking it, its words the closing card's.
	main.player.focus_changed.emit("seal_lamp")
	a.is_true(main.hud.target_hint.text.contains("READ — FREE"),
		"The lamp by the seal is a free read (got '%s')" % main.hud.target_hint.text)
	a.equals(main._target_marker.mode, TargetMarker.Mode.FREE, "with the free bracket")
	var spent_before: int = main.chapter.action_count
	main.player.interaction_requested.emit("seal_lamp")
	a.equals(main.dialogue.visible, true, "Reading it shows its words")
	a.is_true(String(main.dialogue.body_label.text).contains("BAY C · LANE 2 · CLEAR"),
		"which are the lamp's (got '%s')" % main.dialogue.body_label.text)
	_drain(main)
	a.equals(main.chapter.action_count, spent_before, "and spend nothing")

	# And the terminal that was blocked is now the open door.
	main.player.focus_changed.emit("cargo_terminal")
	a.equals(
		main._target_marker.mode,
		TargetMarker.Mode.COMMIT,
		"Meeting a requirement should open the target it blocked"
	)

	# Spend the terminal's first action. It carries a second, still-blocked one -
	# and a target that is half done and half locked must say "not yet", because
	# "nothing more here" would send the player away from a door that will open.
	main.player.interaction_requested.emit("cargo_terminal")
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	_drain(main)
	main.player.focus_changed.emit("cargo_terminal")
	a.is_true(
		main.hud.target_hint.text.contains("NOT YET"),
		"A target with work left behind a requirement must say not-yet, not done"
	)
	a.equals(
		main._target_marker.mode,
		TargetMarker.Mode.LOCKED,
		"Half-spent, half-blocked wears the locked bracket"
	)

	# Work the chain to its last step: both side channels open together then
	# (P6), each a commit. Take Mara's; the terminal's closes with it. The
	# road not taken must say the shift moved past it - not ALREADY LOGGED,
	# which is false, and not NOT YET, which promises a door that will not open.
	for target in ["mara", "surveillance_station", "cargo_terminal"]:
		main.player.interaction_requested.emit(target)
		main.dialogue.dismiss()
		main.dialogue.confirmed.emit()
		_drain(main)
	for target in ["mara", "cargo_terminal"]:
		main.player.focus_changed.emit(target)
		a.equals(main._target_marker.mode, TargetMarker.Mode.COMMIT,
			"With the chain done, the side channel at %s is open" % target)
		# Each says it rules the other out before the keypress (R4-11).
		a.is_true(main.hud.target_hint.text.ends_with("COMMIT — TIME ADVANCES · ONE OF TWO"),
			"The side channel at %s says ONE OF TWO (got '%s')" % [target, main.hud.target_hint.text])
		# And the longer chip stays on screen at the largest text size.
		var canvas = main.hud.get_node_or_null("HudCanvas")
		if canvas != null and canvas.has_method("prompt_chip_rect"):
			main.hud.set_text_scale(1.5)
			var chip: Rect2 = canvas.prompt_chip_rect()
			a.is_true(chip.has_area() and chip.position.x >= 0.0 and chip.end.x <= 640.0,
				"At 150%% the ONE OF TWO chip at %s stays on screen (%s)" % [target, chip])
			main.hud.set_text_scale(1.0)
	# The press at Mara now is the side-channel itself - taking it is what
	# closes the terminal's. Its question's tab says so too.
	main.player.interaction_requested.emit("mara")
	a.equals(String(main.dialogue.speaker_label.text), "COMMIT · ONE OF TWO",
		"The side scene's question is tabbed COMMIT · ONE OF TWO")
	a.equals(main.dialogue.speaker_label.get_theme_color("font_color"), UiPalette.COST,
		"in the cost's amber: it spends the shift")
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	_drain(main)
	main.player.focus_changed.emit("cargo_terminal")
	a.is_true(
		main.hud.target_hint.text.contains("MOVED PAST"),
		"A side-channel excluded by the one you took says the shift moved on"
	)
	a.equals(
		main._target_marker.mode,
		TargetMarker.Mode.SPENT,
		"A closed side-channel wears the quiet bracket"
	)

	# A free read, in the chapter that has one: cheap must look cheap.
	main.advance_to_next_chapter()
	main.advance_to_next_chapter()
	_drain(main)
	main.player.focus_changed.emit("row_board")
	a.is_true(
		main.hud.target_hint.text.contains("FREE"),
		"A free read must say it costs nothing"
	)
	a.equals(main._target_marker.mode, TargetMarker.Mode.FREE, "A free read gets the free bracket")
	a.equals(
		main._target_marker.visible,
		true,
		"The bracket should have moved into the new chapter's room with the player"
	)

	# Walking away clears everything.
	main.player.focus_changed.emit("")
	a.equals(main.hud.target_hint.text, "", "Leaving a target should clear the hint")
	a.equals(main._target_marker.visible, false, "Leaving a target should clear the bracket")

	_cleanup(main)


## Studio review, BUG-01: the corners stand two pixels off the seal console
## (its anchor's frame_rect, 80,80 32x32), on whole world pixels - and a
## corner that would lie over the player is left out, the others kept.
func _test_bracket_frames_the_fitting(a, main) -> void:
	var marker = main._target_marker
	var room_origin: Vector2 = (main.room.get_child(0) as Node2D).global_position
	a.equals(marker.box(), Rect2(room_origin + Vector2(78, 78), Vector2(36, 36)),
		"The bracket frames the seal console, not a square round its anchor")
	var body := main.player as Node2D
	var was := body.global_position
	body.global_position = room_origin + Vector2(84, 118)
	marker.show_at(main._anchor_position("seal_c17"), marker.mode, main._anchor_frame("seal_c17"))
	a.is_true(marker._hidden & 0b0010 != 0, "The corner over the player is left out")
	a.equals(marker._hidden & 0b0101, 0, "The top corners stay")
	body.global_position = room_origin + Vector2(300, 300)
	marker.show_at(main._anchor_position("seal_c17"), marker.mode, main._anchor_frame("seal_c17"))
	a.equals(marker._hidden, 0, "Away from the player, all four corners show")
	body.global_position = was
	# Without a frame, the old square round the anchor.
	marker.show_at(Vector2(200, 200), marker.mode)
	a.equals(marker.box(), Rect2(Vector2(187, 187), Vector2(26, 26)), "No frame: the square round the anchor")
	main._refresh_target_prompt()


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
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
