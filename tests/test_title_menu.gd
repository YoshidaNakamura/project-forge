extends RefCounted

## The front door is a menu, not a cheat sheet.
##
## It used to list keys - "ENTER to continue, R for new game, 1/2/3 to
## replay" - and leave the player to read. Now the offers are entries you
## move through and confirm, which is the difference between a door and a
## sign about a door. Two things must stay true while that changes: ENTER on
## an untouched menu still does what ENTER always did (so every player and
## every older test lands where they expect), and the keys themselves keep
## working as direct routes. What is new is that ENTER must follow the
## SELECTION - a menu whose confirm ignores the cursor is a decoration.

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree")
	if tree == null:
		return
	var save_root := "user://saves_test_title_menu_%d" % Time.get_ticks_usec()
	_test_first_launch_offers_one_way_in(a, save_root)
	_test_enter_follows_the_selection(a, save_root)


## A player with no record is offered exactly one way in (and the settings,
## which are not a way in), and ENTER takes the way in.
func _test_first_launch_offers_one_way_in(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	# The desktop build also offers QUIT, last (studio review, R2-10).
	a.equals(main.title_screen.entries.size(), 3, "A first launch offers one way in, the settings and QUIT")
	a.equals(
		String((main.title_screen.entries[2] as Dictionary).get("action", "")),
		"quit",
		"QUIT comes last"
	)
	a.equals(
		String((main.title_screen.entries[1] as Dictionary).get("action", "")),
		"settings",
		"The settings come after the way in"
	)
	a.equals(
		String((main.title_screen.entries[0] as Dictionary).get("action", "")),
		"start",
		"That one way in starts the shift"
	)
	a.equals(main.title_screen.selected, 0, "The menu opens on its first entry")
	main._unhandled_input(_action("ui_accept"))
	a.equals(main.title_screen.visible, false, "ENTER on the only entry opens the shift")
	# One action spent, so what this launch leaves is a record (R4-12: a
	# shift one with nothing done in it is not).
	main.commit_interaction(load("res://scripts/core/interaction_result.gd").from_content(main._find_interaction("log_seal")))
	_cleanup(main, false)


## With a record there are two offers, and ENTER must honour which one the
## cursor is on - including the one that throws the record away.
func _test_enter_follows_the_selection(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	a.equals(main.title_screen.entries.size(), 4, "A launch with a record offers continue, restart, the settings and QUIT")
	a.equals(
		String((main.title_screen.entries[1] as Dictionary).get("action", "")),
		"restart",
		"The second offer is the one that starts over"
	)

	main._unhandled_input(_action("ui_down"))
	a.equals(main.title_screen.selected, 1, "DOWN moves the cursor")
	a.equals(
		String(main.title_screen.current().get("action", "")),
		"restart",
		"The cursor reports what it is on"
	)
	main._unhandled_input(_action("ui_down"))
	main._unhandled_input(_action("ui_down"))
	main._unhandled_input(_action("ui_down"))
	a.equals(main.title_screen.selected, 0, "The cursor wraps rather than sticking")
	main._unhandled_input(_action("ui_up"))
	a.equals(main.title_screen.selected, 3, "UP wraps the other way")
	a.equals(String(main.title_screen.current().get("action", "")), "quit", "onto QUIT")
	main._unhandled_input(_action("ui_up"))
	a.equals(main.title_screen.selected, 2, "UP again is the settings")
	# SETTINGS opens the pause menu over the title, and ESC comes back.
	main._unhandled_input(_action("ui_accept"))
	a.equals(main.pause_menu.visible, true, "ENTER on SETTINGS opens the settings")
	a.equals(main.title_screen.visible, true, "The title stays behind the settings")
	main.pause_menu._unhandled_input(_action("ui_cancel"))
	a.equals(main.pause_menu.visible, false, "ESC closes the settings")
	main._unhandled_input(_action("ui_up"))
	a.equals(main.title_screen.selected, 1, "UP moves back onto NEW GAME")

	# The record exists right now; confirming NEW GAME must be what clears it.
	a.equals(
		main.saves.peek_chapter_id().is_empty(),
		false,
		"There should be a record to discard before the test discards it"
	)
	# Studio review, R2-10: the first ENTER only asks.
	main._unhandled_input(_action("ui_accept"))
	a.equals(main.title_screen.erase_armed(), true, "The first ENTER on NEW GAME asks again")
	a.equals(
		main.saves.peek_chapter_id().is_empty(),
		false,
		"One ENTER erases nothing"
	)
	main._unhandled_input(_action("ui_accept"))
	a.equals(
		main.saves.peek_chapter_id().is_empty(),
		true,
		"ENTER twice on NEW GAME starts over instead of continuing the old shift"
	)
	_cleanup(main, true)


func _action(name: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = name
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


func _cleanup(main, clear_saves: bool) -> void:
	if clear_saves and main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
