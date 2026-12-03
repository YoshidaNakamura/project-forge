extends SceneTree

## Batch 82 probe (written by Claude, Game Lab, from the spec before Cursor's
## run). The opening trial with real frames and events pushed through the
## viewport, which the suite's harness cannot give:
## - a left click on the room skips the scene, a right click and the keys A
##   and L do not, and L opens nothing under it (B130: the scene's root is a
##   STOP control whose clicks are read in _unhandled_input);
## - while the scene is up, at the wide shot and after the camera has closed
##   in, its box keeps off the player's figure and the HUD's plates;
## - after a skip during line 1 the camera glances at the first step, and once
##   it is back on the player the edge arrow carries its name plate at 100%
##   and at 150% (at 150% the plate was missing on the captures of 30/11).
## godot --headless --path <worktree> --script res://tests/lo82_opening_probe.gd   (stand-in APPDATA)
## Prints LO82 ok / LO82 FAIL lines and "LO82 SUMMARY fails=N".

const SettingsService := preload("res://scripts/app/settings_service.gd")
const AUDIO_PLAYERS := ["TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue"]
const SCREEN := Rect2(0, 0, 640, 360)

var _fails := 0


func _initialize() -> void:
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_run()


func _check(ok: bool, what: String) -> void:
	if ok:
		print("LO82 ok ", what)
	else:
		_fails += 1
		print("LO82 FAIL ", what)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _boot(tag: String, scale: float):
	SettingsService.opening_forced = 1
	var save_root := "user://saves_probe82_%s_%d" % [tag, Time.get_ticks_usec()]
	var s := SettingsService.new(save_root + "_settings.json")
	s.set_language("en")
	s.set_text_scale(scale)
	s.save_settings()
	var main = load("res://scenes/main.tscn").instantiate()
	for player_name in AUDIO_PLAYERS:
		var audio = main.get_node_or_null(player_name)
		if audio != null:
			main.remove_child(audio)
			audio.free()
	main.configure_for_test(save_root)
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.add_child(main)
	if main.content.is_empty():
		main.boot()
	await _frames(10)
	main._dismiss_title()
	await _frames(5)
	return main


func _drop(main) -> void:
	SettingsService.opening_forced = -1
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.remove_child(main)
	main.queue_free()
	await _frames(5)


func _click(button: int, at: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = at
		e.global_position = at
		root.push_input(e)
		await _frames(3)


func _key(code: int) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		root.push_input(e)
		await _frames(3)


func _figure(main) -> Rect2:
	var sprite := main.player.get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return Rect2()
	return sprite.get_global_transform_with_canvas() * sprite.get_rect()


func _run() -> void:
	await _frames(5)
	await _events()
	for scale in [1.0, 1.25, 1.5]:
		await _box(scale)
		await _after_a_skip(scale)
		await _sweep(scale)
	print("LO82 SUMMARY fails=%d" % _fails)
	quit(1 if _fails > 0 else 0)


func _events() -> void:
	var main = await _boot("events", 1.0)
	_check(main.opening_up(), "events: the scene is up")
	var stood: Vector2 = main.player.global_position
	await _click(MOUSE_BUTTON_RIGHT, Vector2(320, 150))
	_check(main.opening_up(), "a right click through the viewport leaves the scene up")
	await _key(KEY_A)
	await _frames(20)
	_check(main.opening_up(), "the key A through the viewport leaves the scene up")
	_check(main.player.global_position.is_equal_approx(stood), "...and the player has not moved (%s, was %s)" % [main.player.global_position, stood])
	await _key(KEY_L)
	_check(main.opening_up(), "the key L through the viewport leaves the scene up")
	_check(main.shift_log == null or not main.shift_log.visible, "...and the shift log is not opened under it")
	await _click(MOUSE_BUTTON_LEFT, Vector2(320, 150))
	_check(not main.opening_up(), "a left click on the room, through the viewport, ends the scene")
	await _drop(main)
	# On the box itself too: a player clicks where the words are.
	var again = await _boot("events_box", 1.0)
	var at := Vector2(320, 300)
	if again.opening_up() and again.opening.has_method("box_rect"):
		at = (again.opening.box_rect() as Rect2).get_center()
	await _click(MOUSE_BUTTON_LEFT, at)
	_check(not again.opening_up(), "a left click on the text box ends the scene too (at %s)" % at)
	await _drop(again)


func _box_now(main, where: String) -> void:
	if not main.opening_up():
		_check(false, "%s: the scene is still up" % where)
		return
	if not main.opening.has_method("box_rect"):
		_check(false, "%s: the scene answers box_rect()" % where)
		return
	var box: Rect2 = main.opening.box_rect()
	var figure := _figure(main)
	_check(box.has_area() and SCREEN.encloses(box), "%s: the box %s is on the screen" % [where, box])
	_check(figure.has_area() and not box.intersects(figure), "%s: the box %s keeps off the player's figure %s" % [where, box, figure])
	var canvas = main.hud.get_node_or_null("HudCanvas")
	if canvas != null:
		for plate in [canvas.status_plate_rect(), canvas.duty_plate_rect()]:
			if (plate as Rect2).has_area():
				_check(not box.intersects(plate), "%s: the box %s keeps off the HUD plate %s" % [where, box, plate])


func _box(scale: float) -> void:
	var tag := "text %d%%" % roundi(scale * 100.0)
	var main = await _boot("box", scale)
	await _wait(1.0)
	_box_now(main, "%s, 1 s in (the wide shot, zoom %s)" % [tag, main._room_camera().zoom.x])
	# Every frame of the camera's way in and of lines 2 and 3: the rules hold,
	# and the box does not hop about (never back to a place it left, and it
	# changes place without changing size at most once).
	var seen: Array = []
	var moves := 0
	var broken := 0
	var until := Time.get_ticks_msec() + 14500
	while Time.get_ticks_msec() < until and main.opening_up():
		await process_frame
		if not main.opening_up():
			break
		var box: Rect2 = main.opening.box_rect()
		var figure := _figure(main)
		if not SCREEN.encloses(box) or box.intersects(figure):
			broken += 1
		if seen.is_empty() or not (seen[-1] as Rect2).is_equal_approx(box):
			if not seen.is_empty() and (seen[-1] as Rect2).size.is_equal_approx(box.size):
				moves += 1
			seen.append(box)
	var back := 0
	for i in range(2, seen.size()):
		for j in range(0, i - 1):
			if (seen[j] as Rect2).is_equal_approx(seen[i]):
				back += 1
	_check(broken == 0, "%s: on no frame of 15.5 s is the box off the screen or on the figure (%d frames)" % [tag, broken])
	_check(back == 0, "%s: the box never goes back to a place it left (%d times; places %s)" % [tag, back, str(seen)])
	_check(moves <= 1, "%s: the box changes place without changing size at most once (%d; places %s)" % [tag, moves, str(seen)])
	_check(seen.size() >= 4, "%s: the box grew with lines 2, 3 and 4 (%d shapes)" % [tag, seen.size()])
	_box_now(main, "%s, 15.5 s in (zoom %s)" % [tag, main._room_camera().zoom.x])
	await _drop(main)


func _after_a_skip(scale: float) -> void:
	var tag := "text %d%%" % roundi(scale * 100.0)
	var main = await _boot("skip", scale)
	await _wait(1.0)
	var camera = main._room_camera()
	_check(not camera.is_glancing(), "%s: nothing glances during line 1" % tag)
	main.skip_opening()
	await _frames(2)
	var glanced := false
	var until := Time.get_ticks_msec() + 14000
	while Time.get_ticks_msec() < until:
		await process_frame
		if camera.is_glancing():
			glanced = true
		elif glanced and is_equal_approx(camera.zoom.x, camera.follow_zoom):
			break
	_check(glanced, "%s: after a skip during line 1 the camera glances at the first step" % tag)
	await _wait(1.0)
	_check(not main._is_modal_ui_open(), "%s: nothing modal is up after the skip" % tag)
	var pointer = main._objective_pointer
	var target: Vector2 = main.get_viewport().get_canvas_transform() * (pointer.target_world as Vector2)
	var arrow: bool = bool(pointer._place.get("visible", false))
	_check(arrow or SCREEN.has_point(target), "%s: the seal is on the screen (%s) or the arrow points at it (%s)" % [tag, target, arrow])
	if arrow:
		var plate: Rect2 = pointer.label_rect()
		_check(String(pointer.label) != "", "%s: the arrow has the fitting's name ('%s')" % [tag, pointer.label])
		_check(plate.has_area() and SCREEN.encloses(plate), "%s: the name plate is drawn beside the arrow (%s, arrow at %s)" % [tag, plate, pointer._place.get("pos")])
		for rect in main.hud.occupied_rects():
			_check(not plate.intersects(rect), "%s: the name plate %s keeps off the HUD's %s" % [tag, plate, rect])
	else:
		print("LO82 note %s: no arrow (the seal is on the screen at %s), so no plate to check" % [tag, target])
	await _drop(main)


## The box gives way wherever the figure stands, and what it gives way to is
## the figure AND the plates: the wide shot is held (the room whole, zoom 1),
## all three lines are shown, and the player is stood at each point of a grid
## over the screen. Somewhere on that grid the bottom band is taken and the box
## has to go up, where the HUD's plates are.
func _sweep(scale: float) -> void:
	var tag := "text %d%%, sweep" % roundi(scale * 100.0)
	var main = await _boot("sweep", scale)
	if not main.opening_up() or not main.opening.has_method("box_rect"):
		_check(false, "%s: the scene is up and answers box_rect()" % tag)
		await _drop(main)
		return
	var camera = main._room_camera()
	camera.establish(600.0)
	await _frames(3)
	main.opening.step(14.0)
	await _frames(2)
	_check(is_equal_approx(camera.zoom.x, 1.0), "%s: the wide shot is held (zoom %s)" % [tag, camera.zoom.x])
	_check((main.opening.line_rects() as Array).size() == 4, "%s: four lines are shown" % tag)
	var first: Rect2 = main.opening.box_rect()
	var to_world: Transform2D = main.get_viewport().get_canvas_transform().affine_inverse()
	var moved := 0
	var went_up := 0
	for y in [40, 110, 180, 250, 300, 335]:
		for x in [40, 120, 200, 280, 320, 360, 440, 520, 600]:
			main.player.global_position = to_world * Vector2(x, y)
			await _frames(2)
			if not main.opening_up():
				_check(false, "%s: the scene is still up with the player at (%d, %d)" % [tag, x, y])
				continue
			_box_now(main, "%s, player at screen (%d, %d)" % [tag, x, y])
			var box: Rect2 = main.opening.box_rect()
			if not box.is_equal_approx(first):
				moved += 1
			if box.get_center().y < SCREEN.size.y * 0.5:
				went_up += 1
	_check(moved > 0, "%s: the box moved for the player at least once (%d of 54)" % [tag, moved])
	# At 100% and 125% the box is narrow enough to step aside along the bottom; at 150% it has to go up.
	if scale >= 1.5:
		_check(went_up > 0, "%s: the box went to the top half at least once (%d of 54)" % [tag, went_up])
	await _drop(main)
