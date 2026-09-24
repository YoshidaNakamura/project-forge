extends RefCounted


func run(a) -> void:
	_assert_png_size(a, "res://assets/art/cargo_tiles.png", 256, 256)
	# The cast is drawn at the painted rooms' density (tools/build_cast_hd.py).
	_assert_png_size(a, "res://assets/art/worker.png", 448, 192)
	_assert_png_size(a, "res://assets/art/mara.png", 160, 144)
	_assert_png_size(a, "res://assets/art/rask.png", 160, 144)
	_assert_png_size(a, "res://assets/art/holm.png", 160, 144)
	# DV-4: four breathing frames and three of the head lifting (build_cast_hd.dv4_sheet).
	_assert_png_size(a, "res://assets/art/creature.png", 224, 48)
	_assert_png_size(a, "res://assets/art/crowd_strip.png", 72, 20)
	_assert_png_size(a, "res://assets/art/signs.png", 256, 32)
	# The bay's signs, icons and CCTV still at the rooms' density (tools/build_signs_hd.py).
	_assert_png_size(a, "res://assets/art/signs_hd.png", 256, 64)
	_assert_png_size(a, "res://assets/art/surveillance.png", 128, 72)
	_assert_png_size(a, "res://assets/art/crowd_hd.png", 144, 160)
	# The glass over the gallery crowd (tools/build_backdrops.py), one texel
	# per world pixel like the room around it.
	_assert_png_size(a, "res://assets/art/gallery_pane.png", 80, 16)
	# The bay's landmark: the gantry over the belt and its shadow on the deck.
	_assert_png_size(a, "res://assets/art/gantry.png", 28, 104)
	_assert_png_size(a, "res://assets/art/gantry_shadow.png", 28, 104)
	# World FX on the environment's grid (tools/build_fx_px.py): a hard
	# two-tone contact shadow and a one-pixel mote.
	_assert_png_size(a, "res://assets/art/shadow_px.png", 12, 4)
	_assert_png_size(a, "res://assets/art/mote_px.png", 1, 1)
	var room := load("res://scenes/cargo_room.tscn") as PackedScene
	a.is_true(room != null, "cargo_room.tscn loads")
	if room == null:
		return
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
	# The gallery: the crowd stands behind the glass, cut at the waist, and
	# the pane's opaque sill covers the cut - nobody hangs over the window.
	var crowd := root.get_node_or_null("CrowdBehindGlass") as Node2D
	var pane := root.get_node_or_null("GalleryPane") as Sprite2D
	a.is_true(crowd != null and pane != null, "the gallery crowd and its glass exist")
	if crowd != null and pane != null:
		a.is_true(pane.z_index > crowd.z_index, "the glass draws over the crowd")
		var cut := crowd.position.y - 10.0 + 13.0  # frame 20 world px tall, cut 13 below its top
		var sill := pane.position.y + pane.texture.get_height() - 2.0
		a.is_true(cut <= sill + 0.5, "the crowd ends at the sill (cut %.1f, sill %.1f)" % [cut, sill])
	var lights := 0
	for child in root.get_children():
		if child is PointLight2D:
			lights += 1
	a.is_true(lights <= 3, "at most 3 PointLight2D (got %d)" % lights)
	root.free()


func _assert_png_size(a, path: String, w: int, h: int) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	a.is_true(not bytes.is_empty(), "readable PNG at %s" % path)
	var img := Image.new()
	var err := img.load_png_from_buffer(bytes)
	a.equals(err, OK, "load %s" % path)
	if err != OK:
		return
	a.equals(img.get_width(), w, "%s width" % path)
	a.equals(img.get_height(), h, "%s height" % path)
