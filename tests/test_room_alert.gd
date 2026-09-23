extends RefCounted

## The alarm lights the room: beacons over the lamps, mirrored into the light
## map like every other light. Replacing them (amber, then lockdown red, then
## a new shift's calm) must take their mirrors with them - a mirror left
## pointing at a freed beacon broke the next frame with a script error.


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var room := (load("res://scenes/cargo_room.tscn") as PackedScene).instantiate()
	tree.root.add_child(room)
	var lighting = room.get_node_or_null("AutoLights")
	a.is_true(lighting != null and lighting.has_method("set_alert"), "The room's lighting should take an alarm")
	if lighting == null:
		room.free()
		return
	# The harness runs before the tree does; build the room's lighting the
	# way entering the tree would.
	if not lighting.is_node_ready():
		lighting._ready()
	var mirrors_at_rest: int = lighting._mirrors.size()
	lighting.set_alert(Color(0.95, 0.66, 0.23), 1)
	a.is_true(lighting._beacons.size() > 0, "The first threshold should raise beacons")
	a.equals(
		lighting._mirrors.size(),
		mirrors_at_rest + lighting._beacons.size(),
		"Every beacon should be drawn into the light map"
	)
	lighting.set_alert(Color(0.93, 0.32, 0.28), 2)
	a.equals(
		_stale(lighting),
		0,
		"Replacing the beacons must drop the old ones' mirrors"
	)
	lighting.set_alert(Color(0.95, 0.66, 0.23), 0)
	a.equals(lighting._beacons.size(), 0, "A calm shift has no beacons")
	a.equals(_stale(lighting), 0, "and no mirrors of beacons that are gone")
	a.equals(lighting._mirrors.size(), mirrors_at_rest, "The light map is back to the room's own lights")
	room.free()


func _stale(lighting) -> int:
	var count := 0
	for entry in lighting._mirrors:
		var light = entry["light"]
		if not is_instance_valid(light) or (light as Node).is_queued_for_deletion():
			count += 1
	return count
