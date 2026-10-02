extends RefCounted

## Every decisive screen answers its keys with a sound (studio review round
## 3, R3-10), and the table that gates the levels (assets/audio/sfx_levels.json)
## knows where each cue is played. UiMotion.cue adds a one-shot player under
## the node that asked - out of a tree (this harness) it is added and never
## played - so each wiring is asserted as the player it leaves behind, with
## the stream the table names.

const MainScript := preload("res://scripts/app/main.gd")
const LEVELS_PATH := "res://assets/audio/sfx_levels.json"


func run(a) -> void:
	_test_table_names_the_live_sites(a)
	_test_refusals(a)


## The table's rows for the cues the code plays: wired, and told where.
func _test_table_names_the_live_sites(a) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_PATH))
	a.is_true(parsed is Dictionary, "sfx_levels.json parses")
	if not parsed is Dictionary:
		return
	var cues: Dictionary = (parsed as Dictionary).get("cues", {})
	for name in ["ui_refuse"]:
		var row: Dictionary = cues.get(name, {})
		a.is_true(not row.is_empty(), "%s has a row" % name)
		a.is_true(bool(row.get("wired", true)), "%s is wired" % name)
		a.is_true(not String(row.get("played_by", "")).is_empty(), "%s says who plays it" % name)
	a.is_true(String(cues.get("ui_refuse", {}).get("played_by", "")).contains("_on_interaction_requested"),
		"ui_refuse names Main's refused press (R3-05)")


## A refused press at a fitting (R3-05) sounds the refusal, at the table's
## gain, under Main.
func _test_refusals(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var main = _boot(tree, "user://saves_test_cue_refuse_%d" % Time.get_ticks_usec())
	if main == null:
		return
	# The terminal waits on the seal (reconcile_manifest requires seal_logged):
	# E there is refused.
	a.equals(main.interaction.request_target("cargo_terminal", main.chapter.flags), false,
		"The cargo terminal is shut at second zero")
	main._on_interaction_requested("cargo_terminal")
	a.equals(_players_under(main, "ui_refuse").size(), 1, "The refused press plays ui_refuse under Main")
	a.equals(_gain(main, "ui_refuse"), -8.0, "...at the table's -8 dB")
	_free(tree, main)


func _boot(tree: SceneTree, save_root: String):
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	main.configure_for_test(save_root)
	main.saves.clear_saves()
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	main._dismiss_title()
	for _step in 12:
		if main.dialogue == null or not main.dialogue.visible:
			break
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	return main


func _free(tree: SceneTree, main) -> void:
	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


## The one-shot players under `node` (any depth) whose stream is `cue`.wav.
static func _players_under(node: Node, cue: String) -> Array:
	var found: Array = []
	for child in node.get_children():
		var player := child as AudioStreamPlayer
		if player != null and player.stream != null \
				and String(player.stream.resource_path).ends_with("/%s.wav" % cue):
			found.append(player)
		found.append_array(_players_under(child, cue))
	return found


## The gain of the last such player, or NAN.
static func _gain(node: Node, cue: String) -> float:
	var players := _players_under(node, cue)
	if players.is_empty():
		return NAN
	return float((players[players.size() - 1] as AudioStreamPlayer).volume_db)
