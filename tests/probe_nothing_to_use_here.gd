extends SceneTree

## Lô 39 (hidden; written from the spec in BRIEF-MUC-22.md before any code change).
## E pressed with nothing usable in reach, in each of the three shifts' rooms:
##   - touching something solid in the direction the worker faces -> "E · NOTHING TO USE HERE";
##   - open floor (nothing solid within two tiles)               -> "E · NOTHING IN REACH — WALK CLOSER";
##   - a fitting in reach                                        -> that fitting's own prompt, no miss line.
## Prints "LO39COUNT ..." per room (counts only). LO39_ALL=1 presses every contact spot, not a sample.

const AssertionsScript := preload("res://tests/test_assertions.gd")
const AUDIO_PLAYERS := ["TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
const NEW_LINE := "E · NOTHING TO USE HERE"
const OLD_LINE := "E · NOTHING IN REACH — WALK CLOSER"
const T := 16
const SAMPLE_CAP := 60
const OPEN_CAP := 8
const FACINGS := {"N": Vector2(0, -1), "S": Vector2(0, 1), "E": Vector2(1, 0), "W": Vector2(-1, 0)}


func _initialize() -> void:
	_go()


func _go() -> void:
	var a = AssertionsScript.new()
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var main = _boot(a, "user://saves_test_lo39_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.chapter_cards = false
	main._dismiss_title()
	for shift in 3:
		if shift > 0:
			a.is_true(main.advance_to_next_chapter(), "shift %d follows" % (shift + 1))
		_clear_panels(main)
		await _probe_room(a, main, shift + 1)
	_cleanup(main)
	if a.failures.is_empty():
		print("ONE PASSED")
	else:
		for f in a.failures:
			print("FAIL: ", f)
	quit(0)


func _probe_room(a, main, shift: int) -> void:
	for _k in 6:
		await physics_frame
	var player = main.player
	var room: Node = player.get_parent()
	for _k in 10:
		if not main._is_modal_ui_open():
			break
		_clear_panels(main)
		await physics_frame
	a.is_true(not main._is_modal_ui_open(), "shift %d: no panel is up when the probe starts" % shift)
	player.controls_enabled = true
	player.nearby_targets.clear()
	main.hud.controls_until_msec = 0
	var solid := {}
	var layers: Array = []
	for child in room.get_children():
		if child is TileMapLayer:
			layers.append(child)
	for layer in layers:
		layer.update_internals()
		for cell in layer.get_used_cells():
			var d: TileData = layer.get_cell_tile_data(cell)
			if d != null and d.get_collision_polygons_count(0) > 0:
				solid[cell] = true
	a.is_true(solid.size() > 20, "shift %d: the room has solid cells (%d)" % [shift, solid.size()])
	var shape := player.get_node("CollisionShape2D").shape as CapsuleShape2D
	var half_w := shape.radius
	var half_h := shape.height / 2.0
	var all := OS.get_environment("LO39_ALL") == "1"

	# Contact spots: flush against a solid cell, facing it.
	var spots: Array = []
	var seen := {}
	var keys := solid.keys()
	keys.sort_custom(func(p, q): return p.y < q.y or (p.y == q.y and p.x < q.x))
	for cell in keys:
		for side in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var nb: Vector2i = cell + side
			if solid.has(nb) or nb.x < 0 or nb.y < 0:
				continue
			var pos := Vector2(nb * T) + Vector2(8, 8)
			if side.y > 0:
				pos.y = float((cell.y + 1) * T) + half_h
			elif side.y < 0:
				pos.y = float(cell.y * T) - half_h
			elif side.x > 0:
				pos.x = float((cell.x + 1) * T) + half_w
			else:
				pos.x = float(cell.x * T) - half_w
			var key := "%d,%d,%d" % [int(pos.x * 10), int(pos.y * 10), side.x * 3 + side.y]
			if seen.has(key):
				continue
			seen[key] = true
			var toward := Vector2(-side.x, -side.y)
			player.position = pos
			var xf: Transform2D = player.global_transform
			if player.test_move(xf, Vector2.ZERO):
				continue
			if not player.test_move(xf, toward * 1.0):
				continue
			spots.append([pos, toward])
	a.is_true(spots.size() >= 8, "shift %d: contact spots found (%d)" % [shift, spots.size()])
	var stride := 1 if all else maxi(1, int(ceil(float(spots.size()) / float(SAMPLE_CAP))))
	var pressed := 0
	var new_n := 0
	var old_n := 0
	var other_n := 0
	var i := 0
	while i < spots.size():
		var spot: Array = spots[i]
		i += stride
		var text := _press_at(main, spot[0], spot[1])
		pressed += 1
		if text == NEW_LINE:
			new_n += 1
		elif text == OLD_LINE:
			old_n += 1
		else:
			other_n += 1
			a.is_true(false, "shift %d: contact at %s shows '%s'" % [shift, spot[0], text])
	a.equals(new_n, pressed, "shift %d: every contact spot says NOTHING TO USE HERE (%d of %d)" % [shift, new_n, pressed])

	# Open floor: nothing solid within two tiles, any way the worker faces.
	var open_cells: Array = []
	for x in range(2, 60):
		for y in range(2, 40):
			var c := Vector2i(x, y)
			var clear := true
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					if solid.has(c + Vector2i(dx, dy)):
						clear = false
			if clear:
				open_cells.append(c)
	var open_pressed := 0
	var open_old := 0
	var step := maxi(1, int(open_cells.size() / OPEN_CAP))
	var j := 0
	while j < open_cells.size() and open_pressed < OPEN_CAP * 4:
		var oc: Vector2i = open_cells[j]
		j += step
		var opos := Vector2(oc * T) + Vector2(8, 8)
		player.position = opos
		var oxf: Transform2D = player.global_transform
		if player.test_move(oxf, Vector2.ZERO):
			continue
		var bumps := false
		for f in FACINGS:
			if player.test_move(oxf, FACINGS[f] * 2.0):
				bumps = true
		if bumps:
			continue
		for f in FACINGS:
			var text := _press_at(main, opos, FACINGS[f])
			open_pressed += 1
			if text == OLD_LINE:
				open_old += 1
			else:
				a.is_true(false, "shift %d: open floor at %s facing %s shows '%s'" % [shift, opos, f, text])
	a.is_true(open_pressed >= 8, "shift %d: open-floor presses made (%d)" % [shift, open_pressed])
	a.equals(open_old, open_pressed, "shift %d: open floor keeps WALK CLOSER (%d of %d)" % [shift, open_old, open_pressed])
	print("LO39COUNT shift=%d contact_spots=%d pressed=%d new_line=%d old_line=%d other=%d open_pressed=%d open_old_line=%d" % [shift, spots.size(), pressed, new_n, old_n, other_n, open_pressed, open_old])

	# A fitting in reach keeps its own prompt, even against a solid prop.
	var target_id := ""
	for anchor in room.get_node("InteractionAnchors").get_children():
		if anchor.has_meta("target_id"):
			target_id = String(anchor.get_meta("target_id"))
			break
	a.is_true(target_id != "", "shift %d: the room has a fitting" % shift)
	if target_id != "" and not spots.is_empty():
		var s0: Array = spots[0]
		_place(main, s0[0], s0[1])
		main._miss_hint_until = 0
		main._on_player_focus_changed(target_id)
		var prompt := String(main.hud.target_hint.text)
		a.is_true(prompt != "" and prompt != NEW_LINE and prompt != OLD_LINE, "shift %d: a fitting in reach shows its own prompt ('%s')" % [shift, prompt])
		main.player.interaction_missed.emit()
		a.equals(String(main.hud.target_hint.text), prompt, "shift %d: a miss with a fitting in focus does not cover its prompt" % shift)
		main._on_player_focus_changed("")
		main._miss_hint_until = 0
		main._refresh_target_prompt()


func _place(main, pos: Vector2, toward: Vector2) -> void:
	var player = main.player
	player.position = pos
	player.velocity = Vector2.ZERO
	player._facing = player._facing_of(toward)
	player.nearby_targets.clear()


func _press_at(main, pos: Vector2, toward: Vector2) -> String:
	_place(main, pos, toward)
	main._miss_hint_until = 0
	main._focused_target = ""
	main.hud.controls_until_msec = 0
	main.hud.show_target_hint("")
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	main.player._unhandled_input(ev)
	if OS.get_environment("LO39_DBG") == "1":
		print("DBG text=[", main.hud.target_hint.text, "] miss_until=", main._miss_hint_until, " now=", Time.get_ticks_msec(), " alpha=", main.hud.controls_alpha(), " modal=", main._is_modal_ui_open(), " ctl=", main.player.controls_enabled, " focus=[", main._focused_target, "]")
	return String(main.hud.target_hint.text)


func _clear_panels(main) -> void:
	for _i in 30:
		if main.dialogue != null and main.dialogue.visible and not main.dialogue.awaiting_confirmation:
			main.dialogue.dismiss()
			main._on_dialogue_dismissed()
		else:
			break
	main._sync_player_controls()


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio := main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()
