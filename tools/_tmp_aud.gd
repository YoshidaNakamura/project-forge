extends SceneTree
func _initialize() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	main.configure_for_test("user://audiocheck")
	root.add_child(main)
	print("main in tree: ", main.is_inside_tree())
	for n in ["CargoAmbience", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]:
		var p := main.get_node_or_null(n)
		print("  %-16s exists=%s in_tree=%s playing=%s" % [n, p != null,
			p.is_inside_tree() if p != null else false,
			p.playing if p != null else false])
	# drive one action and see whether cues error
	if main.interaction.request_target("seal_c17", main.chapter.flags):
		main.commit_interaction(main.interaction.confirm())
	print("after one commit, time cue playing: ", main.time_advance_cue.playing)
	quit(0)
