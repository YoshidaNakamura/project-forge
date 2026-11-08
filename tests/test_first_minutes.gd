extends RefCounted

## A stranger's first minutes (teardown 85, 08/11/2026; build 66).
##
## The stranger-eye review of build 64 found three things in the first
## minutes of play that cost a new player time or trust:
## - the commit plate's ENTER chip looks like a button, and two clicks on it
##   did nothing (fault 6);
## - after the briefing, the first step - seal C-17 - is off screen, and the
##   player wandered for minutes before finding it (fault 4);
## - coming back to a shift already under way replayed the supervisor's
##   recorded briefing and the HOW THE SHIFT RUNS page every time (fault 7).
##
## These tests hold the fixes to the brief, not to the code that makes them.

const RoomCameraScript := preload("res://scripts/presentation/room_camera.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_the_enter_chip_takes_a_click(a)
	_test_a_glance_goes_to_the_point_and_comes_back(a)
	_test_the_first_shift_glances_at_its_first_step(a)
	_test_continuing_a_shift_under_way_skips_the_briefing(a)
	_test_continuing_an_untouched_shift_keeps_the_briefing(a)
	_test_a_damaged_record_keeps_the_briefing(a)
	_test_a_player_who_finished_a_run_gets_no_glance(a)


## Fault 6: a click on the plate's ENTER chip commits, as ENTER does. A click
## anywhere else on the plate still commits nothing (committing spends the
## shift), and the chip keeps the plate's opening guard.
func _test_the_enter_chip_takes_a_click(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var confirmed: Array = []
	panel.confirmed.connect(func() -> void: confirmed.append(true))
	var plate := {"prompt": "Log it?", "confirmation": "COMMIT - TIME ADVANCES", "spent": 0, "budget": 7}

	panel.present_confirmation(plate)
	panel._finish_reveal()
	panel._opened_msec = Time.get_ticks_msec() - panel.OPEN_GUARD_MS - 1
	var chip: Rect2 = panel.confirm_chip_rect()
	a.is_true(chip.has_area(), "The plate shows where its ENTER chip is")
	panel._unhandled_input(_click(Vector2(chip.position.x - 120.0, chip.get_center().y)))
	a.equals(confirmed.size(), 0, "A click beside the chip commits nothing")
	a.equals(panel.awaiting_confirmation, true, "and the plate keeps asking")
	# The same row's ESC back chip starts just right of the ENTER chip.
	panel._unhandled_input(_click(Vector2(chip.end.x + 24.0, chip.get_center().y)))
	a.equals(confirmed.size(), 0, "A click on the row's ESC back chip commits nothing")
	a.equals(panel.awaiting_confirmation, true, "and the plate keeps asking")
	a.is_true(chip.size.x < 120.0, "The ENTER chip is the key and its word, not the whole row (%s)" % str(chip))
	panel._unhandled_input(_click(chip.get_center()))
	a.equals(confirmed.size(), 1, "A click on the ENTER chip commits, as ENTER does")
	a.equals(panel.awaiting_confirmation, false, "and the plate is down")

	panel.present_confirmation(plate)
	panel._finish_reveal()
	panel._opened_msec = Time.get_ticks_msec()
	panel._unhandled_input(_click(panel.confirm_chip_rect().get_center()))
	a.equals(confirmed.size(), 1, "A click on the chip as the plate opens commits nothing (the open guard)")
	a.equals(panel.awaiting_confirmation, true, "and the plate keeps asking")
	panel.dismiss()

	panel.present("MARA", "A plain line.")
	a.equals(panel.confirm_chip_rect(), Rect2(), "No plate, no chip")
	tree.root.remove_child(panel)
	panel.free()


## Fault 4, the camera's half: a glance eases to a world point, holds there,
## and comes back to the player. The steady camera (a motion setting) never
## glances.
func _test_a_glance_goes_to_the_point_and_comes_back(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var room := Node2D.new()
	room.name = "Room"
	var player := Node2D.new()
	player.name = "Player"
	player.position = Vector2(120, 300)
	room.add_child(player)
	var camera := Camera2D.new()
	camera.set_script(RoomCameraScript)
	room.add_child(camera)
	tree.root.add_child(room)
	camera._ready()
	var on_player: Vector2 = camera._aim()
	var point := Vector2(300, 60)

	camera.glance(point, 1.0)
	a.is_true(camera.is_glancing(), "A glance is under way")
	camera._step_glance(camera.GLANCE_EASE / 2.0)
	var halfway: Vector2 = camera._aim()
	a.is_true(halfway != on_player and halfway != point, "Halfway in, the frame is on its way")
	camera._step_glance(camera.GLANCE_EASE / 2.0 + 0.01)
	a.equals(camera._aim(), point, "Eased in, the frame aims at the point")
	camera._step_glance(0.9)
	a.equals(camera._aim(), point, "...and holds there")
	camera._step_glance(0.2 + camera.GLANCE_EASE + 0.01)
	a.equals(camera._aim(), on_player, "Then it comes back to the player")
	a.equals(camera.is_glancing(), false, "and the glance is over")

	camera.glance(point, 1.0)
	camera.snap_to_target()
	a.equals(camera.is_glancing(), false, "A snap to the player cuts a glance short")
	a.equals(camera._aim(), on_player, "...and aims at the player")

	# Under an establishing shot the frame is wide: the glance waits for it.
	camera.establish(4.0)
	camera.glance(point, 1.0)
	camera._step_glance(2.0)
	a.equals(camera._aim(), on_player, "A glance waits while the wide shot holds")
	a.equals(camera.is_glancing(), true, "...still pending")
	camera._establish = 1.0  # the shot settled (its tween does not run here)
	camera._step_glance(camera.GLANCE_EASE + 0.01)
	a.equals(camera._aim(), point, "Then it runs in full")
	camera.snap_to_target()

	camera.steady = true
	camera.glance(point, 1.0)
	a.equals(camera.is_glancing(), false, "The steady camera does not glance")
	tree.root.remove_child(room)
	room.free()


## Fault 4, the game's half: on a fresh run's first shift, once the briefing
## and the time rule are read, the camera glances at the first step - the
## same spot the edge arrow points to - once.
func _test_the_first_shift_glances_at_its_first_step(a) -> void:
	var save_root := "user://saves_test_first_minutes_glance_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	var camera = main._room_camera()
	a.is_true(camera != null and camera.has_method("glance"), "The room has a camera that can glance")
	a.equals(camera.is_glancing(), false, "No glance while the briefing is up")
	_read_every_line(main)
	a.equals(main.dialogue.visible, false, "The briefing and the time rule are read")
	var pointer = main._objective_pointer
	a.is_true(pointer != null and pointer.target_world != Vector2.INF, "The first step has a place in the room")
	a.equals(camera.is_glancing(), true, "Then the camera glances at the first step")
	a.equals(camera._glance_at, pointer.target_world, "...where the edge arrow points")
	camera.snap_to_target()
	main._on_dialogue_dismissed()
	a.equals(camera.is_glancing(), false, "Once a run: another dismissal does not glance again")
	_cleanup(main)


## Fault 7: CONTINUE into a shift already under way opens on the shift - its
## card, then the room - without the recorded briefing or the time rule page.
## Both stay in the shift log, where they were written the first time.
func _test_continuing_a_shift_under_way_skips_the_briefing(a) -> void:
	var save_root := "user://saves_test_first_minutes_resume_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	_commit_first_action(main)
	a.equals(main.chapter.action_count, 1, "One action is spent")
	_read_every_line(main)
	var briefing_speaker := String((main.content.get("briefing", {}) as Dictionary).get("speaker", ""))
	_shutdown(main)

	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	a.equals(relaunched._had_save_at_boot, true, "The relaunch finds the record")
	relaunched._dismiss_title()
	a.equals(relaunched.chapter.action_count, 1, "The shift comes back with its action spent")
	var spoken := _speakers_until_quiet(relaunched)
	a.is_true(not briefing_speaker in spoken, "CONTINUE does not play the recorded briefing again")
	a.is_true(not relaunched.TIME_RULE_TITLE in spoken, "...nor the HOW THE SHIFT RUNS page")
	var logged := str(relaunched._transcript)
	a.is_true(logged.contains(relaunched.TIME_RULE_TITLE), "Both are still in the shift log")
	# A later line read and put away runs the glance's own checks.
	relaunched._on_dialogue_dismissed()
	a.equals(relaunched._room_camera().is_glancing(), false, "and a continuing player gets no first-step glance")
	_cleanup(relaunched)


## A damaged record is announced by a banner that dismissing the briefing
## clears: CONTINUE then keeps the briefing, as before build 66.
func _test_a_damaged_record_keeps_the_briefing(a) -> void:
	var save_root := "user://saves_test_first_minutes_damaged_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	_commit_first_action(main)
	_read_every_line(main)
	var briefing_speaker := String((main.content.get("briefing", {}) as Dictionary).get("speaker", ""))
	_shutdown(main)
	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	relaunched._show_recovery_notice("Your saved shift could not be read.")
	relaunched._dismiss_title()
	a.equals(String(relaunched.dialogue.speaker_label.text), briefing_speaker,
		"With the recovery banner up, CONTINUE plays the briefing")
	_read_every_line(relaunched)
	a.equals(relaunched.recovery_notice.visible, false, "and reading it clears the banner")
	_cleanup(relaunched)


## The glance is for a first time: not for a player who has played a run to
## its end (a new game reloads Main, so a flag alone would forget).
func _test_a_player_who_finished_a_run_gets_no_glance(a) -> void:
	var save_root := "user://saves_test_first_minutes_finished_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main.progress.record_ending("redirect", [])
	a.equals(main.progress.replay_unlocked(), true, "A finished run is on record")
	main._dismiss_title()
	_read_every_line(main)
	a.equals(main._room_camera().is_glancing(), false, "Shift one opens with no glance for them")
	_cleanup(main)


## A record with nothing spent is a new shift in all but name: the title
## offers BEGIN, not CONTINUE, and the briefing plays as it always did.
func _test_continuing_an_untouched_shift_keeps_the_briefing(a) -> void:
	var save_root := "user://saves_test_first_minutes_untouched_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	var briefing_speaker := String((main.content.get("briefing", {}) as Dictionary).get("speaker", ""))
	_shutdown(main)
	var relaunched = _boot(a, save_root)
	if relaunched == null:
		return
	relaunched._dismiss_title()
	a.equals(relaunched.dialogue.visible, true, "An untouched shift opens on a line")
	a.equals(String(relaunched.dialogue.speaker_label.text), briefing_speaker, "...the briefing, as before")
	_cleanup(relaunched)


func _click(at: Vector2) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	click.global_position = at
	return click


## Moves every queued line on, the way a reader pressing ENTER would, and
## returns who spoke.
func _speakers_until_quiet(main) -> Array:
	var spoken: Array = []
	for _i in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		spoken.append(String(main.dialogue.speaker_label.text))
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return spoken


func _read_every_line(main) -> void:
	_speakers_until_quiet(main)


## The first action the shift allows that spends time, committed as the
## game commits it.
func _commit_first_action(main) -> void:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if not bool(action.get("advances_time", false)):
			continue
		if not main.interaction.conditions_met(action, main.chapter.flags):
			continue
		main.commit_interaction(InteractionResult.from_content(action))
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
