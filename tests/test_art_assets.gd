extends RefCounted


func run(a) -> void:
	_assert_png_size(a, "res://assets/art/cargo_tiles.png", 256, 256)
	_assert_png_size(a, "res://assets/art/worker.png", 96, 96)
	_assert_png_size(a, "res://assets/art/mara.png", 80, 72)
	_assert_png_size(a, "res://assets/art/crowd_strip.png", 72, 20)
	_assert_png_size(a, "res://assets/art/signs.png", 256, 32)
	_assert_png_size(a, "res://assets/art/surveillance.png", 320, 180)
	var room := load("res://scenes/cargo_room.tscn") as PackedScene
	a.is_true(room != null, "cargo_room.tscn loads")
	var root := room.instantiate()
	var expected := {
		"SealC17": "seal_c17",
		"CargoTerminal": "cargo_terminal",
		"Mara": "mara",
		"SurveillanceStation": "surveillance_station",
	}
	for node_name in expected.keys():
		var area := root.get_node_or_null("InteractionAnchors/%s" % node_name) as Area2D
		a.is_true(area != null, "anchor exists: %s" % node_name)
		if area == null:
			continue
		a.equals(area.collision_layer, 2, "%s layer 2" % node_name)
		a.equals(String(area.get_meta("target_id", "")), expected[node_name], "%s target_id" % node_name)
	var lights := 0
	for child in root.get_children():
		if child is PointLight2D:
			lights += 1
	a.is_true(lights <= 3, "at most 3 PointLight2D (got %d)" % lights)
	root.free()


func _assert_png_size(a, path: String, w: int, h: int) -> void:
	var img := Image.new()
	var err := img.load(path)
	if err != OK:
		var bytes := FileAccess.get_file_as_bytes(path)
		a.is_true(not bytes.is_empty(), "read bytes for %s" % path)
		if bytes.is_empty():
			return
		err = img.load_png_from_buffer(bytes)
	a.equals(err, OK, "load %s" % path)
	if err != OK:
		return
	a.equals(img.get_width(), w, "%s width" % path)
	a.equals(img.get_height(), h, "%s height" % path)
