extends RefCounted

## What the game says can now be said twice.
##
## This is a game made of text, and every line of it used to be one keypress
## from gone - a briefing skimmed too fast, a threshold line dismissed by
## reflex. The transcript records what the chapter has presented, the L panel
## reads it back, and the record survives what a browser session survives:
## closing the tab mid-shift.
##
## Three boundaries matter as much as the recording. A new shift opens a new
## page, or Chapter 1's lines would sit on top of Chapter 2's log. The record
## is bounded, or the save file grows with every re-presented card until
## browser storage gives out. And L is a reading key, not an interrupting one:
## it must do nothing while a card or a panel already owns the screen.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_log_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()

	# The briefing is on the record before anything is done.
	a.is_true(
		_log_bodies(main).any(func(b: String) -> bool: return b.contains("Night shift, Bay C")),
		"The briefing should be the log's first entry"
	)

	# L while the briefing card is up must not open the log over it.
	main._unhandled_input(_l_key())
	a.equals(
		main.shift_log.visible,
		false,
		"L must not interrupt a card that is already on screen"
	)
	_drain(main)

	# Work an action; its shift-log line joins the record.
	main.player.interaction_requested.emit("seal_c17")
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	_drain(main)
	a.is_true(
		_log_bodies(main).any(func(b: String) -> bool: return b.contains("Outer stripe over the hazard mark")),
		"A committed action's readout should be re-readable"
	)

	# Threshold lines travel ONLY the queue path - if this line is missing, the
	# recorder came off the queue and half the chapter's prose is unrecorded.
	main.player.interaction_requested.emit("cargo_terminal")
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	_drain(main)
	main.player.interaction_requested.emit("mara")
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	_drain(main)
	a.is_true(
		_log_bodies(main).any(func(b: String) -> bool: return b.contains("That tone means the bay stops")),
		"The threshold's NPC line should be on the record"
	)

	# But its confirmation prompt is a question, not record.
	a.equals(
		_log_bodies(main).any(func(b: String) -> bool: return b.contains("COMMIT — TIME ADVANCES")),
		false,
		"Confirmation prompts do not belong in the log"
	)

	# Now the panel itself, on a clear screen.
	main._unhandled_input(_l_key())
	a.equals(main.shift_log.visible, true, "L on a clear screen should open the shift log")
	a.equals(main._is_modal_ui_open(), true, "Reading the log must stop the player walking")
	var body := main.shift_log.get_node("Root/Body") as RichTextLabel
	a.is_true(
		body != null and body.text.contains("Outer stripe over the hazard mark"),
		"The panel should show what the shift has said"
	)
	main.shift_log._unhandled_input(_l_key())
	a.equals(main.shift_log.visible, false, "L again should close the log")

	# Reading is free: the counter has not moved for any of this.
	a.equals(main.chapter.action_count, 3, "Opening the log must never advance time")

	# The record survives the tab closing - it rides the checkpoint.
	var snapshot: Dictionary = main.make_snapshot()
	main._transcript = []
	main._restore_snapshot(snapshot)
	a.is_true(
		_log_bodies(main).any(func(b: String) -> bool: return b.contains("Outer stripe over the hazard mark")),
		"The record should survive a save and reload"
	)

	# A duplicate of the last line is dropped, or the holding card fills the log.
	var before: int = main._transcript.size()
	main._log_line("END", "the same card")
	main._log_line("END", "the same card")
	a.equals(main._transcript.size(), before + 1, "Re-presented cards must not pile up")

	# Bounded: the save cannot grow without limit.
	for index in main.TRANSCRIPT_LIMIT + 60:
		main._log_line("N", "line %d" % index)
	a.is_true(
		main._transcript.size() <= main.TRANSCRIPT_LIMIT,
		"The transcript must hold its cap"
	)

	# A new shift opens a new page, and its own briefing starts it.
	a.equals(main.advance_to_next_chapter(), true, "There should be a next chapter")
	a.is_true(
		main._transcript.size() <= 2,
		"A new chapter must not inherit the last chapter's log"
	)
	a.is_true(
		_log_bodies(main).any(func(b: String) -> bool: return b.contains("Growth Ring B")),
		"The new chapter's briefing should open its log"
	)

	_cleanup(main)
	_test_the_briefing_is_logged_once(a)


## CONTINUE restores the record and presents the briefing again; the record
## already holds it, so it must not be written twice (R3-02). Two relaunches,
## one briefing.
func _test_the_briefing_is_logged_once(a) -> void:
	var save_root := "user://saves_test_log_once_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_drain(main)
	main.player.interaction_requested.emit("seal_c17")
	main.dialogue.dismiss()
	main.dialogue.confirmed.emit()
	_drain(main)
	a.equals(_briefings(main), 1, "One boot, one briefing on the record")
	_shutdown(main)

	var second = _boot(a, save_root)
	if second == null:
		return
	a.equals(second._had_save_at_boot, true, "The relaunch finds the record")
	second._dismiss_title()
	a.equals(_briefings(second), 1, "CONTINUE does not log the briefing again")
	_shutdown(second)

	var third = _boot(a, save_root)
	if third == null:
		return
	third._dismiss_title()
	a.equals(_briefings(third), 1, "Nor does a second CONTINUE")
	_cleanup(third)


func _briefings(main) -> int:
	var count := 0
	for body in _log_bodies(main):
		if String(body).contains("Night shift, Bay C"):
			count += 1
	return count


## Drop the Main but keep every file - this is the tab closing.
func _shutdown(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


func _log_bodies(main) -> Array:
	var bodies: Array = []
	for entry in main._transcript:
		bodies.append(String((entry as Dictionary).get("body", "")))
	return bodies


func _l_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_L
	key.pressed = true
	return key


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
