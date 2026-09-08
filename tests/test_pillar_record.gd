extends RefCounted

## A filed conclusion has to remember whether it was the right one.
##
## The player is never told - the design withholds correctness until the ending
## resolver (spec section 14), which decides from the five pillar verdicts which
## endings are offered at all. Nothing else in the run can reconstruct it later:
## by the time the game ends, the chapter that defined the hypothesis is no
## longer loaded. If it is not recorded at file time it is gone.

const AUDIO_PLAYERS := [
	"CargoAmbience", "TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = _boot(a, "user://saves_test_pillar_%d" % Time.get_ticks_usec())
	if main == null:
		return

	# Both of chapter 1's conclusions are reachable from the same board state;
	# only one is canonical, and the record has to tell them apart.
	var canonical_id := ""
	var wrong_id := ""
	for report_def in main.content.get("reports", []):
		if bool((report_def as Dictionary).get("is_canonical", false)):
			canonical_id = String((report_def as Dictionary).get("id", ""))
		else:
			wrong_id = String((report_def as Dictionary).get("id", ""))
	a.is_true(not canonical_id.is_empty(), "Chapter 1 should have a canonical conclusion")
	a.is_true(not wrong_id.is_empty(), "Chapter 1 should have a non-canonical conclusion")

	main._record_pillar(wrong_id)
	a.equals(main.pillars.size(), 1, "Filing a conclusion should record one pillar")
	if main.pillars.size() == 1:
		var filed: Dictionary = main.pillars[0]
		a.equals(
			filed.get("is_canonical", null),
			false,
			"A pillar filed on the wrong conclusion must be recorded as not canonical"
		)
		a.equals(String(filed.get("hypothesis", "")), wrong_id, "The pillar names what was filed")

	# The verdict has to survive a save and reload, or the resolver reads a run
	# that never happened.
	var snapshot: Dictionary = main.make_snapshot()
	main.pillars = []
	main._restore_snapshot(snapshot)
	a.equals(main.pillars.size(), 1, "Pillars should survive a snapshot round trip")
	if main.pillars.size() == 1:
		a.equals(
			(main.pillars[0] as Dictionary).get("is_canonical", null),
			false,
			"The canonical verdict must survive save and reload"
		)
	var validated: Dictionary = main.saves.validate(snapshot)
	a.equals(validated.get("ok", false), true, "A snapshot carrying pillar verdicts should validate")

	_cleanup(main)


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
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
