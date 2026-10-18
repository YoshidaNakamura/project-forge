extends RefCounted

## The light map on a steady camera (round 5 performance pass). Nothing
## wobbles there, so the room's light SubViewport draws one frame and holds
## it, and is asked for one more frame only when what it holds changes - an
## alarm's colour above all. Off the steady camera it draws every frame, as
## before. The re-arm is UPDATE_ONCE set again: SubViewport has no
## request_update(), and the first draft of this pass called one.

func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var room := (load("res://scenes/cargo_room.tscn") as PackedScene).instantiate()
	tree.root.add_child(room)
	var lighting = room.get_node_or_null("AutoLights")
	a.is_true(lighting != null, "Bay C has its lights")
	if lighting == null:
		room.free()
		return
	if not lighting.is_node_ready():
		lighting._ready()
	var map: SubViewport = lighting._map
	a.is_true(map != null, "A painted room builds its light map")
	if map == null:
		room.free()
		return
	a.equals(map.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "A moving camera's light map draws every frame")

	lighting.steady = true
	lighting._process(0.016)
	a.equals(map.render_target_update_mode, SubViewport.UPDATE_ONCE, "On a steady camera the map is asked for one frame")
	# What the engine does after that one frame.
	map.render_target_update_mode = SubViewport.UPDATE_DISABLED
	lighting._process(0.016)
	a.equals(map.render_target_update_mode, SubViewport.UPDATE_DISABLED, "...and, with nothing changed, not for another")

	lighting.set_alert(Color(0.9, 0.2, 0.1), 2)
	lighting._process(0.016)
	a.equals(map.render_target_update_mode, SubViewport.UPDATE_ONCE, "An alarm on a steady camera asks the map to draw again")
	# ...once: the alarm's red holds still on a steady camera instead of
	# throbbing, so the map is not re-armed on the next frames.
	var red: Color = lighting._night.color
	map.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in 3:
		await_frame(lighting, i)
	a.equals(map.render_target_update_mode, SubViewport.UPDATE_DISABLED, "A steady camera's alarm does not pulse the light map")
	a.equals(lighting._night.color, red, "...and the room's red holds still")

	lighting.steady = false
	lighting._process(0.016)
	a.equals(map.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "Leaving the steady camera goes back to every frame")
	room.free()


## One frame of the room later: the clock moves on, as it would in play.
func await_frame(lighting, index: int) -> void:
	OS.delay_msec(40 + 13 * index)
	lighting._process(0.016)
