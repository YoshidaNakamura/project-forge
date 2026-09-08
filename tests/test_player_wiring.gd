extends RefCounted

## Pressing interact has to do something, in every chapter.
##
## This is the test that should have existed first. Every other test in this
## suite drives InteractionController directly - request_target, confirm,
## commit - which is a fine way to test the rules and a useless way to notice
## that the player is no longer connected to them.
##
## Each chapter's room brings its own Player node. Advancing a chapter frees the
## old room and its player with it, and the signal Main connected at boot went
## with it. The shipped build reached the store page with chapters 2 and 3
## unplayable: you could walk around, stand on the right tile, press interact,
## and nothing happened at all.
##
## So this test goes the long way round on purpose - through the player's own
## signal, for every chapter the game registers - and it will keep doing so for
## chapters that do not exist yet.

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_wiring_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()

	var chapters: int = main.chapter_paths.size()
	a.is_true(chapters >= 3, "The game should register at least three chapters")

	var checked := 0
	while true:
		var id := String(main.content.get("id", ""))
		_assert_interact_reaches_the_game(a, main, id)
		checked += 1
		if not main.advance_to_next_chapter():
			break
		# Clear the briefing the new chapter presents, or the confirmation for
		# the next chapter's first action lands behind it.
		_drain_dialogue(main)

	a.equals(
		checked,
		chapters,
		"Every registered chapter should have been reached and checked"
	)
	_cleanup(main)


## Emit the player's own signal, the way a keypress does, and require that the
## game answers with the confirmation prompt for that action.
func _assert_interact_reaches_the_game(a, main, chapter_id: String) -> void:
	_drain_dialogue(main)
	a.is_true(main.player != null, "%s: the room should provide a player" % chapter_id)
	if main.player == null:
		return
	a.equals(
		main.player.interaction_requested.is_connected(main._on_interaction_requested),
		true,
		"%s: the player's interact signal must reach Main" % chapter_id
	)

	var action := _first_action(main)
	a.is_true(not action.is_empty(), "%s: should have an action available at the start" % chapter_id)
	if action.is_empty():
		return
	var target := String(action.get("target", ""))

	main.player.interaction_requested.emit(target)
	a.equals(
		main.dialogue.visible,
		true,
		"%s: pressing interact at '%s' should raise a prompt" % [chapter_id, target]
	)
	# An action that costs time asks first; one that does not just tells you
	# what you are looking at. Both are answers - silence is the failure.
	a.equals(
		main.dialogue.awaiting_confirmation,
		bool(action.get("advances_time", false)),
		"%s: '%s' should %s" % [
			chapter_id,
			target,
			"ask before it spends an action" if bool(action.get("advances_time", false))
				else "read out without asking",
		]
	)
	# Leave nothing on screen for the next chapter.
	main.dialogue.dismiss()
	main._on_dialogue_dismissed()


## The one interaction whose conditions are already met - what a player could
## do the moment the chapter starts.
func _first_action(main) -> Dictionary:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if String(action.get("kind", "")) == "report":
			continue
		if main.interaction.conditions_met(action, main.chapter.flags):
			return action
	return {}


func _drain_dialogue(main) -> void:
	for _step in 8:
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
