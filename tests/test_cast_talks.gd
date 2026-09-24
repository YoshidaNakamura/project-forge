extends RefCounted

## The room's cast talk when the line on screen is theirs: Mara nods through
## Mara's lines, not Rask's; a short line still reads as said (TALK_MIN); a
## question or a closed panel stops it. And they are solid: a footprint at
## their feet, so the player walks round them, not through them.


func run(a) -> void:
	_test_talk(a)
	_test_footprints(a)
	_test_glances(a)
	_test_creature(a)


## DV-4 breathes on four frames and lifts its head when the player comes to
## the glass, holding it up while they stay.
func _test_creature(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var room := (load("res://scenes/holding_row.tscn") as PackedScene).instantiate()
	tree.root.add_child(room)
	var main = load("res://scripts/app/main.gd").new()
	main._give_cast_presence(room)
	var dv4 := room.get_node_or_null("DV4") as AnimatedSprite2D
	var presence = dv4.get_node_or_null("Presence") if dv4 != null else null
	a.is_true(presence != null and presence.has_method("is_looking"), "DV-4 has a presence of its own")
	if presence != null:
		# The runner works before the tree is live, so nothing has had its ready.
		if not presence.is_node_ready():
			presence._ready()
		a.equals(dv4.sprite_frames.get_frame_count("browse"), 4, "It browses on a four-frame breath")
		a.equals(dv4.sprite_frames.get_frame_count("look"), 3, "...and has three frames to lift its head")
		var player := room.get_node("Player") as Node2D
		player.global_position = dv4.global_position + Vector2(-200, 0)
		presence._process(0.1)
		a.is_true(not presence.is_looking(), "Alone, it keeps browsing")
		player.global_position = dv4.global_position + Vector2(-60, 0)
		presence._process(0.1)
		a.is_true(presence.is_looking(), "Someone at the glass: it looks up")
		a.equals(String(dv4.animation), "look", "...playing the lift")
	main.free()
	tree.root.remove_child(room)
	room.free()


## Alone, they face the room and now and then glance aside, then come back.
func _test_glances(a) -> void:
	var presence = load("res://scripts/presentation/npc_presence.gd").new()
	presence._glance_in = 5.0
	a.equals(presence._idle_facing(1.0), "s", "Between glances they face the room")
	presence._glance_in = 0.0
	var side: String = presence._idle_facing(0.1)
	a.is_true(side == "e" or side == "w", "A glance goes to one side")
	a.equals(presence._idle_facing(0.5), side, "...and holds there a moment")
	presence._idle_facing(3.0)
	a.equals(presence._idle_facing(0.1), "s", "...then they look back")
	presence.free()


func _test_footprints(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var room := (load("res://scenes/cargo_room.tscn") as PackedScene).instantiate()
	tree.root.add_child(room)
	var main = load("res://scripts/app/main.gd").new()
	main._give_cast_presence(room)
	var body := room.get_node_or_null("MaraSpriteFootprint") as StaticBody2D
	a.is_true(body != null, "Mara stands on a solid footprint: the player walks round her")
	if body != null:
		var sprite := room.get_node("MaraSprite") as Node2D
		a.equals(body.position, sprite.position + Vector2(0, main.FOOTPRINT_DROP), "The footprint is at her feet")
		a.equals(body.collision_layer, 1, "On the layer the player's body collides with")
	a.is_true(room.get_node_or_null("CrowdBehindGlassFootprint") == null, "The crowd behind the glass needs none")
	var player = room.get_node_or_null("Player")
	a.is_true(player != null and "mara" in player.people,
		"The worker knows Mara is a person: E at her is a conversation, not a reach")
	main.free()
	tree.root.remove_child(room)
	room.free()


func _test_talk(a) -> void:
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
