extends RefCounted

## The score plays on under the pause menu. The menu's MUSIC row sets the
## score's volume, but with the tree paused the score stopped with the world,
## so the row was set in silence (QA, 21/10). Only the score is spared: the
## world, and the cues that belong to it, still stop. The suite runs before
## the tree does, so it reads the process mode each node ends up with rather
## than pausing a live tree.

const CUES := ["TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.configure_for_test("user://saves_test_music_pause_%d" % Time.get_ticks_usec())
	main.saves.clear_saves()
	main.chapter_cards = false
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()

	a.equals(_mode(main), Node.PROCESS_MODE_PAUSABLE, "The world stops under the pause")
	a.is_true(main.music_bed != null, "Main has its score")
	if main.music_bed != null:
		a.equals(_mode(main.music_bed), Node.PROCESS_MODE_ALWAYS,
			"The score plays on under the pause, and out of it, so the MUSIC row is heard while it is set")
	for cue_name in CUES:
		var cue := main.get_node_or_null(cue_name) as Node
		a.is_true(cue != null, "Main has its %s" % cue_name)
		if cue != null:
			a.equals(_mode(cue), Node.PROCESS_MODE_PAUSABLE, "%s stops with the world" % cue_name)

	if main.saves != null:
		main.saves.clear_saves()
	if main.settings != null:
		main.settings.clear()
	tree.root.remove_child(main)
	main.free()


## The process mode a node runs by: its own, or the nearest ancestor's that
## is not INHERIT; the root's default is PAUSABLE.
func _mode(node: Node) -> int:
	var at := node
	while at != null:
		if at.process_mode != Node.PROCESS_MODE_INHERIT:
			return at.process_mode
		at = at.get_parent()
	return Node.PROCESS_MODE_PAUSABLE
