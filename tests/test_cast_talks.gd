extends RefCounted

## The room's cast talk when the line on screen is theirs: Mara nods through
## Mara's lines, not Rask's; a short line still reads as said (TALK_MIN); a
## question or a closed panel stops it.


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var panel = (load("res://scenes/ui/dialogue_panel.tscn") as PackedScene).instantiate()
	tree.root.add_child(panel)
	var script = load("res://scripts/presentation/npc_presence.gd")
	var mara = script.new()
	mara.voice = "MARA"
	mara.dialogue = panel
	var rask = script.new()
	rask.voice = "RASK"
	rask.dialogue = panel

	a.is_true(not mara.is_talking(0.0), "Nobody talks while the panel is closed")
	panel.present("MARA", "There it is.")
	a.equals(panel.line_speaker(), "MARA", "The panel says whose line is up")
	a.is_true(mara.is_talking(0.0), "Mara talks through her own line")
	a.is_true(not rask.is_talking(0.0), "Rask does not talk through Mara's line")
	panel._finish_reveal()
	a.is_true(mara.is_talking(1.0), "A line already out still reads as said for TALK_MIN")
	a.is_true(not mara.is_talking(0.5), "...and past it she stops")
	panel.present("RASK", "Tags printed before intake.")
	a.is_true(rask.is_talking(0.0), "A new speaker starts talking at once")
	panel.dismiss()
	a.equals(panel.line_speaker(), "", "A closed panel has no speaker")
	a.is_true(not rask.is_talking(0.0), "Closing the panel stops the talk")

	mara.free()
	rask.free()
	tree.root.remove_child(panel)
	panel.free()
