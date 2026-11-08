extends RefCounted

## E with nothing in reach is answered (build 69; oss study 04, Escoria: every
## verb has a default answer, so a press is never met with silence).
##
## Before build 69, E pressed away from every fitting did nothing at all - no
## sound, no line - and a stranger learning the keys reads silence as a
## broken game (teardown 85, source E5). The brief: the press is answered
## where E's own words go, for a moment; a fitting in reach keeps its own
## line; nothing answers while a panel is up.

const PlayerControllerScript := preload("res://scripts/player/player_controller.gd")
const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	_test_the_player_reports_a_press_on_nothing(a)
	_test_main_answers_a_press_on_nothing(a)


## The player tells E-on-nothing apart from E-on-something, and keeps the
## guard after its controls come back.
func _test_the_player_reports_a_press_on_nothing(a) -> void:
	var player = PlayerControllerScript.new()
	a.is_true(player.has_signal("interaction_missed"), "The player can say E found nothing")
	if not player.has_signal("interaction_missed"):
		player.free()
		return
	var missed: Array = []
	var asked: Array = []
	player.interaction_missed.connect(func() -> void: missed.append(true))
	player.interaction_requested.connect(func(target_id: String) -> void: asked.append(target_id))
	player.controls_enabled = true
	player._controls_back_msec = Time.get_ticks_msec() - player.INTERACT_GUARD_MS - 1
	player._unhandled_input(_interact_key())
	a.equals(missed.size(), 1, "E with nothing in reach is reported")
	a.equals(asked, [], "...and asks nothing of any target")
	player.nearby_targets.append("seal_c17")
	player._unhandled_input(_interact_key())
	a.equals(asked, ["seal_c17"], "E with a fitting in reach asks that fitting")
	a.equals(missed.size(), 1, "...and is not a miss")
	player.nearby_targets.clear()
	player.controls_enabled = false
	player._unhandled_input(_interact_key())
	a.equals(missed.size(), 1, "With the controls off (a panel up), E reports nothing")
	player.controls_enabled = true
	player._unhandled_input(_interact_key())
	a.equals(missed.size(), 1, "Nor does the E that closed the panel (the guard after the controls return)")
	player.free()


## In a shift, a miss shows a line where E's words go; a fitting in reach
## keeps its own line; the line goes after its moment; nothing while a
## panel is up.
func _test_main_answers_a_press_on_nothing(a) -> void:
	var save_root := "user://saves_test_empty_press_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	_read_every_line(main)
	a.is_true(main.has_method("_on_interaction_missed"), "Main answers a press on nothing")
	if not main.has_method("_on_interaction_missed"):
		_cleanup(main)
		return
	a.equals(String(main.hud.target_hint.text), "", "Walking with nothing in reach, E's line is empty")
	main.player.interaction_missed.emit()
	var answer := String(main.hud.target_hint.text)
	a.is_true(not answer.is_empty(), "A press on nothing is answered where E's words go ('%s')" % answer)
	a.is_true(answer.begins_with("E"), "...a line about E")
	# A fitting in reach keeps its own words.
	main._on_player_focus_changed("seal_c17")
	a.is_true(String(main.hud.target_hint.text) != answer, "A fitting in reach keeps its own line")
	main._on_player_focus_changed("")
	# The answer is for a moment.
	main._miss_hint_until = Time.get_ticks_msec() - 1
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), "", "After its moment the line goes")
	# A fitting coming into reach ends the answer: stepping off it within the
	# moment shows nothing (review round 1).
	main.player.interaction_missed.emit()
	main._on_player_focus_changed("seal_c17")
	main._on_player_focus_changed("")
	a.equals(String(main.hud.target_hint.text), "", "Stepping off a fitting does not bring the answer back")
	# Nothing answers under a panel, and closing it does not bring the answer
	# back either.
	main.player.interaction_missed.emit()
	main.dialogue.present("MARA", "Not now.")
	main._sync_player_controls()
	main.player.interaction_missed.emit()
	a.equals(String(main.hud.target_hint.text), "", "Under a panel, a press on nothing is not answered")
	main.dialogue.dismiss()
	main._sync_player_controls()
	a.equals(String(main.hud.target_hint.text), "", "Closing the panel does not bring the answer back")
	# While the first shift's key strip holds, it stays: the strip already
	# says what E is for.
	main.hud.show_controls(25.0)
	main.player.interaction_missed.emit()
	a.equals(String(main.hud.target_hint.text), "", "While the key strip holds, the press does not cover it")
	_cleanup(main)


func _interact_key() -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.physical_keycode = KEY_E
	key.pressed = true
	return key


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
	for _i in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		if main.dialogue.awaiting_confirmation:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()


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
