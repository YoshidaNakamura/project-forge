extends RefCounted

## A replay asks before it erases. On the title a digit - or ENTER on a
## REPLAY SHIFT entry - went back to that shift at once and erased the run in
## progress without a word, while NEW GAME asks twice (R2-10; QA, 21/10).
## Now a replay over a run in progress arms first, and the same press again
## goes; with no run in progress it goes at once, as it did. And the pad's
## sign-off card sends a pad player to REPLAY SHIFT on the title, but no pad
## button reached the title (SELECT starts a new game straight into shift
## one): B on the sign-off now goes back to the title, keeping the record.

const AUDIO_PLAYERS := ["TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var root := "user://saves_test_replay_asks_%d" % Time.get_ticks_usec()

	# A finished run on record (replays unlocked) and a new run in progress.
	var first = _boot(root, true)
	first.progress.record_ending("obedience", [])
	first._dismiss_title()
	# A record is a shift with something done in it (R4-12).
	first.commit_interaction(load("res://scripts/core/interaction_result.gd").from_content(
		first._find_interaction("log_seal")))
	a.is_true(first.saves.save_stable(first.make_snapshot()).get("ok", false), "A run in progress is on disk")
	_free(first)

	var main = _boot(root, false)
	a.is_true(main.title_screen.visible and main.progress.replay_unlocked() and main._had_save_at_boot,
		"The title offers replays over a run in progress")
	a.is_true(main.title_screen.has_method("replay_armed"), "The title says which replay is armed")
	if not main.title_screen.has_method("replay_armed"):
		_cleanup(main)
		return

	# A digit arms; the same digit again replays.
	main._unhandled_input(_key(KEY_2))
	a.is_true(_has_run(main), "A digit on the title does not erase the run in progress at once")
	a.is_true(main.progress.consume_replay_request().is_empty(), "nor ask for the replay")
	a.equals(main.title_screen.replay_armed(), 1, "It arms the replay of shift two")
	main._unhandled_input(_key(KEY_2))
	a.is_true(not _has_run(main), "The same digit again replays: the run in progress goes")
	a.equals(int(main.progress.consume_replay_request().get("chapter_index", -1)), 1, "back to shift two")

	# Moving disarms; another digit arms its own shift instead.
	main.saves.save_stable(main.make_snapshot())
	main._unhandled_input(_key(KEY_3))
	a.equals(main.title_screen.replay_armed(), 2, "A digit arms its shift")
	main._unhandled_input(_key(KEY_DOWN))
	a.equals(main.title_screen.replay_armed(), -1, "Moving through the menu disarms it")
	main._unhandled_input(_key(KEY_3))
	main._unhandled_input(_key(KEY_1))
	a.equals(main.title_screen.replay_armed(), 0, "Another digit arms its own shift instead")
	a.is_true(_has_run(main), "and nothing is erased on the way")

	# ENTER on a REPLAY SHIFT entry arms; ENTER again replays.
	main.title_screen.disarm_erase()
	var entry := -1
	for i in main.title_screen.entries.size():
		var item: Dictionary = main.title_screen.entries[i]
		if String(item.get("action", "")) == "replay" and int(item.get("index", -1)) == 0:
			entry = i
	a.is_true(entry >= 0, "The title lists REPLAY SHIFT 1")
	if entry >= 0:
		main.title_screen.select(entry)
		main._unhandled_input(_key(KEY_ENTER))
		a.is_true(_has_run(main), "ENTER on a REPLAY SHIFT entry does not erase at once")
		a.equals(main.title_screen.replay_armed(), 0, "It arms that replay")
		main._unhandled_input(_key(KEY_ENTER))
		a.is_true(not _has_run(main), "ENTER again replays")
		a.equals(int(main.progress.consume_replay_request().get("chapter_index", -1)), 0, "back to shift one")
	_free(main)

	# With no run in progress there is nothing to lose: a digit goes at once.
	var fresh = _boot(root, true)
	a.is_true(fresh.progress.replay_unlocked() and not fresh._had_save_at_boot,
		"The title offers replays with no run in progress")
	fresh._unhandled_input(_key(KEY_2))
	a.equals(int(fresh.progress.consume_replay_request().get("chapter_index", -1)), 1,
		"With no run in progress a digit replays at once")
	_free(fresh)

	# The pad's sign-off: B goes back to the title, keeping the record.
	var ending = _boot(root, true)
	ending._dismiss_title()
	ending._dialogue_queue.clear()
	if ending.dialogue != null:
		ending.dialogue.dismiss()
	ending._present_ending_close()
	a.is_true(ending._sign_off_up, "The sign-off card is up")
	var pad_b := InputEventJoypadButton.new()
	pad_b.button_index = JOY_BUTTON_B
	pad_b.pressed = true
	# The card's panel hears a press before Main does, as in the tree.
	if ending.dialogue != null:
		ending.dialogue._unhandled_input(pad_b)
	ending._unhandled_input(pad_b)
	a.is_true(bool(ending.get("_returning_to_title")), "B on the sign-off goes back to the title")
	a.is_true(ending.progress.consume_replay_request().is_empty(), "without starting a new game or a replay")
	a.is_true(ending.progress.replay_unlocked(), "and the record of the run stays")
	_cleanup(ending)


func _has_run(main) -> bool:
	var loaded: Dictionary = main.saves.load_with_recovery()
	return not (loaded.get("snapshot", {}) as Dictionary).is_empty()


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	return key


func _boot(root: String, clear: bool):
	var tree := Engine.get_main_loop() as SceneTree
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(root)
	if clear:
		main.saves.clear_saves()
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _free(main) -> void:
	main._set_paused(false)
	if main.get_parent() != null:
		main.get_parent().remove_child(main)
	main.free()


func _cleanup(main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	if main.settings != null:
		main.settings.clear()
	_free(main)
