extends RefCounted

## A refusal that does not name the gap is a riddle stacked on a mystery.
##
## The submit gate used to answer with the developer's sentence - "required
## clues missing" - which told the player that something, somewhere, was
## short. The refusal now names the gap itself: which evidence is not yet
## collected, by its title; which slot holds fewer pieces than it needs, by
## its count. And it counts through the board's own counting rule, so the
## message and the gate can never disagree about what counts.

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_refusal_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main._dismiss_title()
	_drain(main)

	# Nothing collected, nothing placed: ask to file the canonical conclusion.
	var canonical := ""
	for report_def in main.content.get("reports", []):
		if bool((report_def as Dictionary).get("is_canonical", false)):
			canonical = String((report_def as Dictionary).get("id", ""))
	a.is_true(not canonical.is_empty(), "Chapter 1 should have a canonical conclusion")

	main._on_report_requested(canonical)
	a.equals(main.dialogue.visible, true, "A refused report should say so")
	a.equals(
		main.dialogue.speaker_label.text,
		"REPORT BLOCKED",
		"The refusal announces itself as a refusal"
	)
	var body: String = main.dialogue.body_label.text
	a.is_true(
		body.contains("Cradle 2-4, empty at 23:14"),
		"The refusal names the uncollected evidence by its title"
	)
	a.is_true(
		body.contains("ACTOR holds 0 of 1"),
		"The refusal prices the short slot the way the board does"
	)
	a.equals(
		body.contains("required clues missing"),
		false,
		"The developer's sentence stays out of the player's face"
	)

	_cleanup(main)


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
