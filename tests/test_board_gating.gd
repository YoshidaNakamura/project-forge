extends RefCounted

## The case board is a place to arrange what the player has found, not a place to
## read the chapter. Before this was enforced, a player could open the board on
## the first action of Chapter 1 and be shown every clue body plus the relation
## "command_access contradicts mara" - the answer, in a menu, before the first
## duty. No false conclusion in any chapter can be tempting while that is true,
## so this guards it.

const MainScript := preload("res://scripts/app/main.gd")

const CHAPTER_1_CHAIN := [
	"seal_c17", "cargo_terminal", "mara", "surveillance_station", "cargo_terminal",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	a.is_true(tree != null, "Headless runner should provide a SceneTree")
	if tree == null:
		return

	var save_root := "user://saves_test_board_gate_%d" % Time.get_ticks_usec()
	var main = _boot(a, save_root)
	if main == null:
		return

	var board_ui = main.board_ui
	a.is_true(board_ui != null, "Main should expose the case board")
	if board_ui == null:
		_cleanup(main)
		return
	a.is_true(
		board_ui.has_method("_available_nodes") and board_ui.has_method("_available_relations"),
		"Case board should gate what it offers"
	)
	if not board_ui.has_method("_available_nodes"):
		_cleanup(main)
		return

	# --- before a single action -----------------------------------------
	var early_nodes: Array = board_ui._available_nodes()
	for node_id in early_nodes:
		var definition: Dictionary = board_ui.node_definitions.get(String(node_id), {})
		a.is_true(
			String(definition.get("evidence_id", "")).is_empty(),
			"Board must not offer evidence-backed node '%s' before it is collected" % str(node_id)
		)

	var early_relations: Array = board_ui._available_relations()
	for relation in early_relations:
		for endpoint in ["from", "to"]:
			var endpoint_id := String((relation as Dictionary).get(endpoint, ""))
			var definition: Dictionary = board_ui.node_definitions.get(endpoint_id, {})
			a.is_true(
				String(definition.get("evidence_id", "")).is_empty(),
				"Board must not offer a relation through un-collected evidence '%s'" % endpoint_id
			)

	# --- after the chapter's world actions -------------------------------
	for target in CHAPTER_1_CHAIN:
		if main.interaction.request_target(target, main.chapter.flags):
			var result = main.interaction.confirm()
			if result != null:
				main.commit_interaction(result)

	var collected: Array = main.evidence.collected_ids()
	a.is_true(collected.size() > 0, "The chapter should have granted clues by now")

	var late_nodes: Array = board_ui._available_nodes()
	a.is_true(
		late_nodes.size() > early_nodes.size(),
		"Collecting evidence should make more of the board available"
	)
	var late_relations: Array = board_ui._available_relations()
	a.is_true(
		late_relations.size() > early_relations.size(),
		"Collecting evidence should unlock connections between it"
	)

	# Every board node the chapter authored should now be reachable, or the
	# player could not build a complete case.
	a.equals(
		late_nodes.size(),
		board_ui.node_ids.size(),
		"Once every clue is collected the whole board should be available"
	)

	_cleanup(main)


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	# The headless harness runs entirely inside _initialize, so no frame is ever
	# processed and the audio server refuses playback. Drop the audio players
	# before Main enters the tree - this test is about what the board offers, not
	# about sound, and Main already tolerates their absence.
	for player_name in ["CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue",
			"BoardReadyCue", "WarningCue"]:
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
	if main.saves != null and main.saves.has_method("clear_test_files"):
		main.saves.clear_test_files()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
