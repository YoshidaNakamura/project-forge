extends RefCounted

## Pausing, and the settings that outlive a run.
##
## Three things here are easy to get wrong and expensive to ship wrong.
##
## Escape is overloaded - it closes the dialogue, it closes the board, and only
## when nothing is in the way does it mean "pause". If that ordering slips, the
## player pauses every time they dismiss a card.
##
## Pause survives reload_current_scene, so a restart taken from the pause menu
## can boot the next run frozen with no input reaching anything. The menu
## unpauses before it emits, and that ordering is the whole protection.
##
## And the settings file is on the player's disk, or in browser storage where a
## killed tab can truncate it. A bad value there must never reach AudioServer.

const SettingsService := preload("res://scripts/app/settings_service.gd")

const AUDIO_PLAYERS := [
	"TensionBed", "TimeAdvanceCue", "ClueCue", "BoardReadyCue", "WarningCue",
]


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "Headless runner should provide a SceneTree")
		return
	var stamp := Time.get_ticks_usec()
	_test_settings_round_trip(a, "user://settings_test_%d.json" % stamp)
	_test_text_scale(a, "user://settings_text_%d.json" % stamp)
	_test_settings_survive_garbage(a, "user://settings_bad_%d.json" % stamp)
	_test_display_mode(a, "user://settings_display_%d.json" % stamp)
	_test_steady_camera(a, "user://settings_steady_%d.json" % stamp)
	_test_captions(a, "user://settings_captions_%d.json" % stamp)
	_test_near_whole_scale(a)
	_test_escape_only_pauses_when_nothing_is_open(a, "user://saves_test_pause_%d" % stamp)
	_test_restart_leaves_the_tree_running(a, "user://saves_test_unpause_%d" % stamp)
	_test_pad_back_resumes(a, "user://saves_test_back_%d" % stamp)
	_test_menu_answers_a_click(a, "user://settings_click_%d.json" % stamp)
	# Never leave the harness paused for whatever runs next.
	tree.paused = false


## Full screen is a setting like any other: it outlives a run, a value that is
## not a bool never reaches the display server, and the pause menu's DISPLAY
## row sets it (the headless harness has no window; applying is skipped there).
func _test_display_mode(a, path: String) -> void:
	var settings = SettingsService.new(path)
	a.equals(settings.fullscreen(), false, "A first launch opens in a window")
	settings.set_fullscreen(true)
	settings.save_settings()
	var reloaded = SettingsService.new(path)
	reloaded.load_settings()
	a.equals(reloaded.fullscreen(), true, "Full screen survives save and reload")
	a.equals(reloaded.display_mode(), "fill", "Full screen by the old switch fills the screen")
	reloaded.set_display_mode("crisp")
	reloaded.save_settings()
	var crisp = SettingsService.new(path)
	crisp.load_settings()
	a.equals(crisp.display_mode(), "crisp", "Whole-pixel full screen survives save and reload")
	crisp.set_fullscreen(false)
	crisp.set_fullscreen(true)
	a.equals(crisp.display_mode(), "crisp", "F11 back into full screen keeps the whole pixels")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"volumes": {}, "fullscreen": "yes"}')
	file.close()
	var garbled = SettingsService.new(path)
	garbled.load_settings()
	a.equals(garbled.fullscreen(), false, "A non-bool display value is ignored")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"volumes": {}, "display": "stretched"}')
	file.close()
	garbled = SettingsService.new(path)
	garbled.load_settings()
	a.equals(garbled.display_mode(), "window", "An unknown display mode is ignored")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"volumes": {}, "fullscreen": true}')
	file.close()
	var legacy = SettingsService.new(path)
	legacy.load_settings()
	a.equals(legacy.display_mode(), "fill", "Settings from before the modes still open full screen")
	garbled.clear()

	var tree := Engine.get_main_loop() as SceneTree
	var menu_settings = SettingsService.new(path)
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(menu_settings)
	var display_row := -1
	for index in menu._rows.size():
		if String(menu._rows[index].get("kind", "")) == "display":
			display_row = index
	a.is_true(display_row >= 0, "The pause menu should offer a DISPLAY row")
	if display_row >= 0:
		menu.selected = display_row
		menu._adjust(1)
		a.equals(menu_settings.display_mode(), "fill", "RIGHT on DISPLAY chooses full screen")
		menu._adjust(1)
		a.equals(menu_settings.display_mode(), "crisp", "RIGHT again chooses whole pixels")
		menu._adjust(1)
		a.equals(menu_settings.display_mode(), "crisp", "CRISP is the last choice")
		menu._adjust(-1)
		menu._adjust(-1)
		a.equals(menu_settings.fullscreen(), false, "LEFT twice goes back to a window")
	menu_settings.clear()
	tree.root.remove_child(menu)
	menu.free()

## The title answers a click, so the settings must too (round 4, R4-13): a
## web player who clicks in SETTINGS and sees nothing happen reads the game
## as broken. A left click chooses a row and, on its track, sets it there; a
## right click goes back.
func _test_menu_answers_a_click(a, path: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var menu_settings = SettingsService.new(path)
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(menu_settings)
	menu.open(true)
	var origin: Vector2 = menu._rows_origin()
	var rows: Array = menu._rows
	var music := -1
	var display := -1
	var captions := -1
	for index in rows.size():
		var row: Dictionary = rows[index]
		if String(row.get("bus", "")) == "Music":
			music = index
		elif String(row.get("kind", "")) == "display":
			display = index
		elif String(row.get("kind", "")) == "captions":
			captions = index
	a.is_true(music >= 0 and display >= 0 and captions >= 0, "The menu has MUSIC, DISPLAY and CAPTIONS rows")
	var row_y := func(index: int) -> float: return origin.y + index * menu.ROW_HEIGHT + 11.0
	var press := func(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = true
		click.position = at
		menu._input(click)

	# A click on a row's name chooses it and changes nothing.
	var before: float = menu_settings.volume("Music")
	press.call(Vector2(origin.x + 60.0, row_y.call(music)))
	a.equals(menu.selected, music, "A click on MUSIC chooses the row")
	a.equals(menu_settings.volume("Music"), before, "...and leaves its level alone")
	# A click on the track sets the level there, to the nearest step.
	press.call(Vector2(origin.x + 156.0 + menu.TRACK_WIDTH * 0.3, row_y.call(music)))
	a.equals(snappedf(menu_settings.volume("Music"), 0.01), 0.3, "A click three tenths along MUSIC's track sets it to 30%")
	# A stepped row takes the step whose part of the track was clicked.
	press.call(Vector2(origin.x + 156.0 + menu.TRACK_WIDTH, row_y.call(display)))
	a.equals(menu.selected, display, "A click on DISPLAY's track chooses the row")
	a.equals(menu_settings.display_mode(), "crisp", "...and its right end is CRISP")
	press.call(Vector2(origin.x + 156.0, row_y.call(captions)))
	a.equals(menu_settings.captions(), true, "CAPTIONS' left end is ON")
	press.call(Vector2(origin.x + 156.0 + menu.TRACK_WIDTH, row_y.call(captions)))
	a.equals(menu_settings.captions(), false, "...and its right end is OFF")
	# Below the rows a click is nothing; a right click goes back.
	press.call(Vector2(origin.x + 60.0, origin.y + rows.size() * menu.ROW_HEIGHT + 30.0))
	a.equals(menu.selected, captions, "A click below the rows chooses nothing")
	var resumed := [false]
	menu.resume_requested.connect(func() -> void: resumed[0] = true)
	press.call(Vector2(320, 180), MOUSE_BUTTON_RIGHT)
	a.is_true(resumed[0] and not menu.visible, "A right click goes back, as ESC does")
	menu_settings.clear()
	tree.root.remove_child(menu)
	menu.free()


## The steady camera is for players whom motion makes unwell. It has to
## survive a relaunch, sit in the pause menu, and actually hold the frame:
## a room opening under it must not zoom out, and a commit must not push.
func _test_steady_camera(a, path: String) -> void:
	var settings = SettingsService.new(path)
	a.equals(settings.steady_camera(), false, "The camera moves by default")
	settings.set_steady_camera(true)
	settings.save_settings()
	var reloaded = SettingsService.new(path)
	reloaded.load_settings()
	a.equals(reloaded.steady_camera(), true, "A steady camera survives save and reload")
	reloaded.clear()

	var tree := Engine.get_main_loop() as SceneTree
	var menu_settings = SettingsService.new(path)
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(menu_settings)
	var row := -1
	for index in menu._rows.size():
		if String(menu._rows[index].get("kind", "")) == "camera":
			row = index
	a.is_true(row >= 0, "The pause menu should offer a CAMERA row")
	if row >= 0:
		menu.selected = row
		menu._adjust(1)
		a.equals(menu_settings.steady_camera(), true, "RIGHT on CAMERA chooses steady")
	a.equals(
		String(menu._rows[menu._rows.size() - 1].get("kind", "")), "text",
		"TEXT SIZE stays the last row"
	)
	menu_settings.clear()
	tree.root.remove_child(menu)
	menu.free()

	var room := (load("res://scenes/cargo_room.tscn") as PackedScene).instantiate()
	tree.root.add_child(room)
	var camera = room.get_node("Camera2D")
	if not camera.is_node_ready():
		camera._ready()
	camera.steady = true
	camera.establish(1.0)
	a.equals(camera.zoom, Vector2(camera.follow_zoom, camera.follow_zoom),
		"A steady camera opens a room at its close frame, not the wide shot")
	camera.punch()
	a.equals(camera._kick, Vector2.ZERO, "A steady camera does not kick on a commit")
	# A moving camera kicks half a world pixel and keeps its zoom whole; the
	# frame rests on half-pixel steps whatever the player's float position.
	camera.steady = false
	camera.snap_to_target()
	camera.punch(Vector2(0, -10))
	a.equals(camera._kick, Vector2(0, -0.5), "A commit kicks the frame half a world pixel toward the work")
	a.equals(camera.zoom, Vector2(camera.follow_zoom, camera.follow_zoom), "...without leaving the whole zoom")
	var player := room.get_node("Player") as Node2D
	player.global_position = Vector2(203.37, 151.81)
	camera.snap_to_target()
	var twice: Vector2 = camera.global_position * 2.0
	a.is_true(twice.is_equal_approx(twice.round()), "The camera rests on half a world pixel")
	tree.root.remove_child(room)
	room.free()

## Sound captions can be switched off (studio review round 2, deferred): the
## choice outlives a run, sits in the pause menu before TEXT SIZE, and the
## HUD then shows none - and drops the one already on screen.
func _test_captions(a, path: String) -> void:
	var settings = SettingsService.new(path)
	a.equals(settings.captions(), true, "Captions are on by default")
	settings.set_captions(false)
	settings.save_settings()
	var reloaded = SettingsService.new(path)
	reloaded.load_settings()
	a.equals(reloaded.captions(), false, "Captions off survives save and reload")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"volumes": {}, "captions": "no"}')
	file.close()
	var garbled = SettingsService.new(path)
	garbled.load_settings()
	a.equals(garbled.captions(), true, "A non-bool captions value is ignored")
	garbled.clear()

	var tree := Engine.get_main_loop() as SceneTree
	var menu_settings = SettingsService.new(path)
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	menu.configure(menu_settings)
	var fired := [0]
	menu.captions_changed.connect(func() -> void: fired[0] += 1)
	var row := -1
	for index in menu._rows.size():
		if String(menu._rows[index].get("kind", "")) == "captions":
			row = index
	a.is_true(row >= 0, "The pause menu should offer a CAPTIONS row")
	if row >= 0:
		menu.selected = row
		menu._refresh()
		var hint := String((menu.get_node("Root/RowsHint") as Label).text)
		a.is_true(hint.contains("written on screen"), "The hint says what CAPTIONS is for")
		menu._adjust(1)
		a.equals(menu_settings.captions(), false, "RIGHT on CAPTIONS turns them off")
		menu._adjust(-1)
		a.equals(menu_settings.captions(), true, "LEFT turns them back on")
		a.equals(fired[0], 2, "Each switch announces itself so Main can tell the HUD")
		a.equals(row, menu._rows.size() - 2, "CAPTIONS sits just above TEXT SIZE")
	for index in menu._rows.size():
		if String(menu._rows[index].get("kind", "")) == "display":
			menu.selected = index
			menu._refresh()
			var hint := String((menu.get_node("Root/RowsHint") as Label).text)
			a.is_true(hint.contains("CRISP"), "On DISPLAY the hint tells FILL from CRISP")
			a.is_true(hint.begins_with("UP / DOWN"), "The hint keeps its keys first")
	menu_settings.clear()
	tree.root.remove_child(menu)
	menu.free()

	var hud = (load("res://scenes/ui/hud.tscn") as PackedScene).instantiate()
	tree.root.add_child(hud)
	hud.show_caption("[Amber klaxon]")
	var caption: Label = hud.caption_label
	a.equals(caption.text, "Amber klaxon", "A caption shows while captions are on")
	hud.set_captions_enabled(false)
	a.equals(caption.text, "", "Switching captions off drops the one on screen")
	hud.show_caption("[Bulkhead lock]")
	a.equals(caption.text, "", "With captions off none is shown")
	hud.set_captions_enabled(true)
	hud.show_caption("[Bulkhead lock]")
	a.equals(caption.text, "Bulkhead lock", "Back on, captions show again")
	tree.root.remove_child(hud)
	hud.free()


func _test_near_whole_scale(a) -> void:
	a.is_true(SettingsService.near_whole_scale(Vector2i(1280, 720)), "A 1280x720 canvas scales whole (2x)")
	a.is_true(SettingsService.near_whole_scale(Vector2i(1350, 760)), "A canvas a little over 2x scales whole, bordered")
	a.is_true(not SettingsService.near_whole_scale(Vector2i(1536, 864)), "A 2.4x laptop screen keeps fractional scaling")
	a.is_true(SettingsService.near_whole_scale(Vector2i(1920, 1080)), "A 1080p screen is exactly 3x")
	a.is_true(not SettingsService.near_whole_scale(Vector2i(1600, 900)),
		"A 1280x720 embed on a 125% laptop is a 1600x900 canvas, 2.5x - not near whole")

	# The stretch itself (studio review, R3-04). A browser canvas is sized in
	# device pixels and a fractional fit crawls there; from 2x up it takes
	# whole pixels, bordered. The desktop keeps FILL's fraction - the player's
	# explicit choice - and a window keeps the near-whole rule.
	var whole := Window.CONTENT_SCALE_STRETCH_INTEGER
	var fraction := Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	a.equals(SettingsService.stretch_for(Vector2i(1600, 900), "window", true), whole,
		"A 2.5x browser canvas draws at 2x in whole pixels, bordered")
	a.equals(SettingsService.stretch_for(Vector2i(1600, 900), "fill", true), whole,
		"...and FILL on the web, the way to take the screen there, draws whole pixels too")
	a.equals(SettingsService.stretch_for(Vector2i(1600, 900), "fill", false), fraction,
		"FILL on the desktop keeps the fraction the player asked for")
	a.equals(SettingsService.stretch_for(Vector2i(1536, 864), "window", false), fraction,
		"A 2.4x laptop keeps fractional scaling on the desktop")
	a.equals(SettingsService.stretch_for(Vector2i(1280, 720), "window", false), whole,
		"A 1280x720 window is exactly 2x")
	a.equals(SettingsService.stretch_for(Vector2i(1536, 864), "crisp", false), whole,
		"CRISP is whole pixels anywhere")
	a.equals(SettingsService.stretch_for(Vector2i(960, 540), "window", true), fraction,
		"Under 2x a browser canvas keeps the fraction - a 1x picture would waste it")

	# ESC out of browser full screen: the window reports windowed while the
	# setting still says FILL, and the setting follows the window - never the
	# other way round.
	a.equals(SettingsService.display_after_window_mode("fill", DisplayServer.WINDOW_MODE_WINDOWED), "window",
		"A window that left full screen without us puts the setting back to WINDOW")
	a.equals(SettingsService.display_after_window_mode("crisp", DisplayServer.WINDOW_MODE_FULLSCREEN), "crisp",
		"A full-screen window keeps its setting")
	a.equals(SettingsService.display_after_window_mode("window", DisplayServer.WINDOW_MODE_FULLSCREEN), "window",
		"The window never promotes the setting to full screen")


func _test_settings_round_trip(a, path: String) -> void:
	var settings = SettingsService.new(path)
	a.equals(settings.volume("Music"), SettingsService.DEFAULT_VOLUME, "Volumes start at the default")

	settings.set_volume("Music", 0.3)
	var saved: Dictionary = settings.save_settings()
	a.equals(saved.get("ok", false), true, "Settings should save")

	var reloaded = SettingsService.new(path)
	var loaded: Dictionary = reloaded.load_settings()
	a.equals(loaded.get("ok", false), true, "Settings should load")
	a.equals(loaded.get("existed", false), true, "A written settings file should be found")
	a.is_true(
		absf(reloaded.volume("Music") - 0.3) < 0.001,
		"A changed volume should survive save and reload"
	)
	a.equals(
		reloaded.volume("Master"),
		SettingsService.DEFAULT_VOLUME,
		"Untouched buses keep their default"
	)

	# Nudging is clamped, or a held key walks the volume off either end.
	for _step in 30:
		reloaded.nudge("Master", 1)
	a.equals(reloaded.volume("Master"), 1.0, "Volume is clamped at full")
	for _step in 30:
		reloaded.nudge("Master", -1)
	a.equals(reloaded.volume("Master"), 0.0, "Volume is clamped at silence")

	reloaded.clear()


func _test_settings_survive_garbage(a, path: String) -> void:
	# Exactly what a tab killed mid-write leaves behind.
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string('{"volumes": {"Master": "loud", "Music": null, "SFX": 0.25')
		file.close()

	var settings = SettingsService.new(path)
	var loaded: Dictionary = settings.load_settings()
	a.equals(loaded.get("ok", false), false, "Truncated settings should be reported, not parsed")
	a.equals(
		settings.volume("Master"),
		SettingsService.DEFAULT_VOLUME,
		"A damaged settings file must leave the defaults in place"
	)

	# Valid JSON carrying invalid values is the more dangerous case: it parses.
	var file2 := FileAccess.open(path, FileAccess.WRITE)
	if file2 != null:
		file2.store_string('{"volumes": {"Master": "loud", "Music": 9000, "SFX": 0.25}}')
		file2.close()
	var settings2 = SettingsService.new(path)
	var loaded2: Dictionary = settings2.load_settings()
	a.equals(loaded2.get("ok", false), true, "Well-formed settings should load")
	a.equals(
		settings2.volume("Master"),
		SettingsService.DEFAULT_VOLUME,
		"A non-numeric volume must fall back to the default, not reach the mixer"
	)
	a.equals(settings2.volume("Music"), 1.0, "An out-of-range volume is clamped, not obeyed")
	a.is_true(absf(settings2.volume("SFX") - 0.25) < 0.001, "Valid neighbours still load")
	settings2.clear()


func _test_escape_only_pauses_when_nothing_is_open(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	a.is_true(main.pause_menu != null, "Main should carry a pause menu")
	if main.pause_menu == null:
		_cleanup(main)
		return

	# The title card owns the keyboard first: ESC there opens its SETTINGS
	# (QA, 21/10: LANGUAGE lives there), never the shift's pause behind it.
	main._unhandled_input(_escape())
	a.is_true(main.pause_menu.visible and bool(main.pause_menu.from_title),
		"Escape at the title opens the title's SETTINGS, not the shift's pause")
	main.pause_menu.close()
	main._set_paused(false)

	main._dismiss_title()
	a.equals(main.dialogue.visible, true, "The briefing should be up after the title")
	main._unhandled_input(_escape())
	a.equals(
		main.pause_menu.visible,
		false,
		"Escape must dismiss the card in front of the player, never pause behind it"
	)

	# The briefing, then the time rule's own page (R4-08).
	for _page in 2:
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	main._unhandled_input(_escape())
	a.equals(main.pause_menu.visible, true, "Escape with nothing open should pause the shift")
	a.equals(main._is_modal_ui_open(), true, "A paused game must not let the player walk")

	# And the menu actually changes something.
	var before: float = main.settings.volume("Master")
	main.pause_menu.selected = 0
	main.pause_menu._adjust(-1)
	a.is_true(
		main.settings.volume("Master") < before,
		"LEFT on the selected row should lower that bus"
	)

	main.pause_menu._unhandled_input(_escape())
	a.equals(main.pause_menu.visible, false, "Escape in the menu should resume")
	a.equals(main._paused, false, "Resuming should start the world again")
	_cleanup(main)


func _test_restart_leaves_the_tree_running(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	# The briefing, then the time rule's own page (R4-08).
	for _page in 2:
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	main._unhandled_input(_escape())
	a.equals(main._paused, true, "Opening the pause menu should stop the world")

	# Take Main's own handler off first: it reloads the scene, which would tear
	# the harness down mid-test. What is under test is the menu's ordering.
	if main.pause_menu.restart_requested.is_connected(main._restart_run):
		main.pause_menu.restart_requested.disconnect(main._restart_run)
	var spy := _RestartSpy.new()
	main.pause_menu.restart_requested.connect(spy.on_restart)

	var r := InputEventKey.new()
	r.keycode = KEY_R
	r.pressed = true
	# Studio review, R2-10: one R only asks; it erases nothing.
	main.pause_menu._unhandled_input(r)
	a.equals(spy.fired, false, "One R only asks - the record is not erased")
	a.equals(main.pause_menu.erase_armed(), true, "One R arms the second")
	a.equals(main.pause_menu.visible, true, "and the menu stays open")
	# Any other key keeps the record, and the game stays paused.
	var other := InputEventKey.new()
	other.keycode = KEY_A
	other.pressed = true
	main.pause_menu._unhandled_input(other)
	a.equals(main.pause_menu.erase_armed(), false, "Another key disarms it")
	a.equals(main.pause_menu.visible, true, "and the game stays paused")
	a.equals(spy.fired, false, "Disarmed, nothing is erased")
	# R, then R inside the window: that is the new game.
	main.pause_menu._unhandled_input(r)
	main.pause_menu._unhandled_input(r)
	a.equals(spy.fired, true, "R twice in the pause menu asks for a new game")

	# Now the handler itself. Main only reloads the scene when it is inside a
	# tree, and the harness deliberately runs it outside one - so this exercises
	# every line of the restart except the reload, which is exactly the part that
	# has to have already cleared the pause.
	main._restart_run()
	a.equals(
		main._paused,
		false,
		"Restarting must clear the pause before it reloads, or the next run boots frozen"
	)
	_cleanup(main)


## A pad's BACK resumes the shift; it used to erase the record in one press.
func _test_pad_back_resumes(a, save_root: String) -> void:
	var main = _boot(a, save_root)
	if main == null:
		return
	main._dismiss_title()
	# The briefing, then the time rule's own page (R4-08).
	for _page in 2:
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
	main._unhandled_input(_escape())
	var spy := _RestartSpy.new()
	if main.pause_menu.restart_requested.is_connected(main._restart_run):
		main.pause_menu.restart_requested.disconnect(main._restart_run)
	main.pause_menu.restart_requested.connect(spy.on_restart)
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_BACK
	back.pressed = true
	main.pause_menu._unhandled_input(back)
	a.equals(main.pause_menu.visible, false, "BACK on a pad closes the pause")
	a.equals(spy.fired, false, "and never starts a new game")
	_cleanup(main)


class _RestartSpy:
	extends RefCounted
	var fired := false
	func on_restart() -> void:
		fired = true


func _escape() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event


func _boot(a, save_root: String):
	var tree := Engine.get_main_loop() as SceneTree
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		a.is_true(false, "scenes/main.tscn should load")
		return null
	var main = packed.instantiate()
	for player_name in AUDIO_PLAYERS:
		var player := main.get_node_or_null(player_name)
		if player != null:
			main.remove_child(player)
			player.free()
	main.configure_for_test(save_root)
	tree.root.add_child(main)
	if main.content.is_empty():
		main.boot()
	return main


func _cleanup(main) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.paused = false
	if main.has_method("_set_paused"):
		main._set_paused(false)
	if main.saves != null and main.saves.has_method("clear_saves"):
		main.saves.clear_saves()
	if main.settings != null and main.settings.has_method("clear"):
		main.settings.clear()
	if tree != null and main.get_parent() == tree.root:
		tree.root.remove_child(main)
	main.free()


## Spec 17.3: the text-size step persists, snaps, clamps, and actually
## restyles the surfaces a player reads.
func _test_text_scale(a, path: String) -> void:
	var settings = SettingsService.new(path)
	a.equals(settings.text_scale(), 1.0, "Text starts at 100%")

	settings.nudge_text_scale(1)
	a.equals(settings.text_scale(), 1.25, "One step up is 125%")
	for _step in 10:
		settings.nudge_text_scale(1)
	a.equals(settings.text_scale(), 1.5, "Held right clamps at the largest step")
	for _step in 10:
		settings.nudge_text_scale(-1)
	a.equals(settings.text_scale(), 1.0, "Held left clamps at 100%")

	# A stored 1.3 - hand-edited or truncated - must not leak through.
	settings.set_text_scale(1.3)
	a.equals(settings.text_scale(), 1.25, "Off-step values snap to the nearest step")

	settings.set_text_scale(1.5)
	settings.save_settings()
	var reloaded = SettingsService.new(path)
	reloaded.load_settings()
	a.equals(reloaded.text_scale(), 1.5, "The chosen size survives save and reload")
	reloaded.clear()

	# The size must reach the pixels: HUD and dialogue restyle on apply.
	# Authored body size is 12 - Forge Pixel's native line, crisp at 1x.
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn")
	var hud = hud_scene.instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(hud)
	hud.set_text_scale(1.5)
	var action_label: Label = hud.get_node("ActionLabel")
	a.equals(
		action_label.get_theme_font_size("font_size"),
		roundi(12.0 * 1.5),
		"HUD counters scale from their authored size"
	)
	_test_hud_plates_follow_the_words(a, hud)
	tree.root.remove_child(hud)
	hud.free()

	var dialogue_scene: PackedScene = load("res://scenes/ui/dialogue_panel.tscn")
	var dialogue = dialogue_scene.instantiate()
	tree.root.add_child(dialogue)
	dialogue.set_text_scale(1.25)
	a.equals(
		(dialogue.speaker_label as Label).get_theme_font_size("font_size"),
		roundi(12.0 * 1.25),
		"Dialogue speaker line scales"
	)
	_test_dialogue_box_grows_with_the_words(a, dialogue)
	tree.root.remove_child(dialogue)
	dialogue.free()

	# And the row a player actually lands on: last row of the pause menu,
	# one press right, through the menu's own adjust path.
	var menu_settings = SettingsService.new(path)
	var menu_scene: PackedScene = load("res://scenes/ui/pause_menu.tscn")
	var menu = menu_scene.instantiate()
	tree.root.add_child(menu)
	menu.configure(menu_settings)
	var fired := [false]
	menu.text_scale_changed.connect(func() -> void: fired[0] = true)
	menu.selected = menu._rows.size() - 1
	menu._adjust(1)
	a.equals(menu_settings.text_scale(), 1.25, "The menu's last row steps the text size")
	a.is_true(fired[0], "Changing the size announces itself so Main can restyle")
	menu_settings.clear()
	tree.root.remove_child(menu)
	menu.free()


## The status plate's width at 100%, as it was before R3-09, for each
## chapter's state lines in order: GREEN - ROUTINE, then each threshold.
## Build 68 (teardown 85, fault 2): the threshold lines open AMBER - / RED -,
## like GREEN - ROUTINE, instead of ACTION n, which read as a turn counter,
## so their plates are the new words' widths, each narrower than before
## (were 190/225, 193/218, 175/246).
const STATUS_PLATE_WIDTH_TODAY := {
	"cargo_seal_breach": [147.0, 177.0, 200.0],
	"hydroponics_second_growth": [147.0, 180.0, 193.0],
	"genetics_common_stock": [147.0, 164.0, 221.0],
}


## The HUD's plates follow the words (R3-09). hud_canvas used to measure the
## state line at 12 px whatever size the label wore, so at 150% a lockdown
## line ran a third of the screen past its plate; the prompt chip kept a
## 17-px plate under 18-px words; the duty plate grew down over the evidence
## card. Now the status plate is measured at the state line's own size - for
## every threshold line in every chapter, at least the words at 18 px plus
## the lamp's 10 - and at 100% it is the plate it always was.
func _test_hud_plates_follow_the_words(a, hud) -> void:
	var canvas = hud.get_node("HudCanvas")
	var font: Font = canvas.get_theme_default_font()
	var listed: Dictionary = _load_json("res://content/chapters.json")
	var checked := 0
	for path in listed.get("chapters", []):
		var chapter: Dictionary = _load_json(String(path))
		var id := String(chapter.get("id", ""))
		var thresholds: Array = chapter.get("thresholds", [])
		var states: Array = [""]
		for threshold in thresholds:
			states.append(String((threshold as Dictionary).get("id", "")))
		for scale in [1.0, 1.5]:
			hud.configure(int(chapter.get("action_budget", 6)), thresholds)
			hud.set_text_scale(scale)
			for index in states.size():
				if not String(states[index]).is_empty():
					hud.show_threshold(String(states[index]))
				var text: String = hud.state_label.text
				var plate: Rect2 = canvas.status_plate_rect()
				if scale == 1.0:
					var today: Array = STATUS_PLATE_WIDTH_TODAY.get(id, [])
					a.is_true(index < today.size(), "%s: a plate width on record for '%s'" % [id, text])
					if index < today.size():
						a.equals(plate, Rect2(6, 6, float(today[index]), 34),
							"%s: at 100%% the status plate for '%s' is the one it always was" % [id, text])
					a.equals(hud.state_label.position.y, 21.0, "%s: at 100%% the state line sits where it did" % id)
				else:
					var words := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
					a.equals(hud.state_label.get_theme_font_size("font_size"), 18, "%s: the state line wears 18 px at 150%%" % id)
					a.is_true(plate.size.x >= words + 10.0,
						"%s: at 150%% the status plate (%d px) holds '%s' at 18 px (%d) plus the lamp's 10" % [
							id, int(plate.size.x), text, int(words)])
					a.is_true(plate.end.y >= hud.state_label.position.y + 18.0 and plate.position.y < hud.state_label.position.y,
						"%s: at 150%% the status plate holds the state line top to bottom" % id)
				checked += 1
	a.equals(checked, 18, "Every state line of every chapter was measured at both sizes")

	# The prompt chip and its keycap at target_hint's size, bottom where it
	# was; the duty plate at duty_label's size; the evidence card under it.
	hud.set_text_scale(1.0)
	hud.show_target_hint("E · SEAL C-17 · COMMIT — TIME ADVANCES")
	var chip: Rect2 = canvas.prompt_chip_rect()
	a.equals(chip.position.y, 314.0, "At 100% the prompt chip sits where it did")
	a.equals(chip.size.y, 17.0, "...17 px tall")
	hud.set_text_scale(1.5)
	var tall: Rect2 = canvas.prompt_chip_rect()
	a.equals(tall.end.y, 331.0, "At 150% the chip keeps its bottom edge")
	a.is_true(tall.size.y >= 18.0 + 4.0, "...and is tall enough for 18-px words (%d)" % int(tall.size.y))
	a.is_true(tall.size.x > chip.size.x, "...and wider, measured at the words' own size")
	# show_evidence rests the card on evidence_card_top(). The card itself
	# needs the tree, and this harness runs inside _initialize, before the
	# root is in it (show_evidence returns without a card) - so the line is
	# asserted here and the card is seen in the 150% capture.
	var chapter_1: Dictionary = _load_json("res://content/chapter_1.json")
	hud.set_text_scale(1.0)
	hud.show_duties(chapter_1.get("duties", []), {})
	var duties: Rect2 = canvas.duty_plate_rect()
	a.equals(duties.size.y, 3.0 * 12.0 + 8.0, "At 100% the duty plate is a line a duty, plus 8")
	a.equals(Vector2(duties.end.x, duties.position.y), Vector2(634, 6), "At 100% the duty plate hangs where it did")
	a.equals(hud.evidence_card_top(), 60.0, "At 100% the evidence card arrives at 60")
	hud.set_text_scale(1.5)
	var duties_tall: Rect2 = canvas.duty_plate_rect()
	a.equals(duties_tall.size.y, 3.0 * 18.0 + 8.0, "At 150% the duty plate is a row of 18 a duty")
	a.is_true(duties_tall.size.x > duties.size.x, "...and wider, measured at the duties' own size")
	a.equals(hud.evidence_card_top(), maxf(60.0, duties_tall.end.y + 6.0),
		"At 150%% the evidence card arrives under the duty plate (%d under %d)" % [
			int(hud.evidence_card_top()), int(duties_tall.end.y)])
	a.is_true(hud.evidence_card_top() > 60.0, "...which is lower than its usual 60")
	hud.set_text_scale(1.0)


## The dialogue box grows for a line the text size makes too tall for it
## (R3-09), capped; past the cap the body scrolls. At 100% nothing moves:
## the box and the column are the rects they always were.
func _test_dialogue_box_grows_with_the_words(a, dialogue) -> void:
	var panel_script = load("res://scripts/ui/dialogue_panel.gd")
	var chapter_1: Dictionary = _load_json("res://content/chapter_1.json")
	var briefing: Dictionary = chapter_1.get("briefing", {})
	var briefing_text := String(briefing.get("text", ""))
	var backdrop: Control = dialogue.get_node("Backdrop")
	var body: RichTextLabel = dialogue.body_label

	dialogue.set_text_scale(1.0)
	dialogue.present(String(briefing.get("speaker", "")), briefing_text)
	a.equals(Rect2(backdrop.position, backdrop.size), Rect2(12, 246, 616, 108),
		"At 100% the briefing's box is the one it always was")
	a.equals(Rect2(body.position, body.size), Rect2(114, 256, 400, 94),
		"At 100% the briefing's column is the one it always was")
	a.equals(dialogue.box_top(), 246.0, "box_top() is the box's top edge")
	a.equals(body.scroll_active, false, "A line that fits does not scroll")
	var conclusion: Dictionary = chapter_1.get("conclusion_copy", {})
	var conclusion_text := "\n\n".join([
		String(conclusion.get("body", "")), String(conclusion.get("command_line", "")),
		String(conclusion.get("npc_line", "")),
	])
	dialogue.present(String(conclusion.get("title", "")), conclusion_text)
	# The conclusion's nine lines of 12 need 108: the box grows to hold them
	# in the reading column (R3-08's leftovers). It used to take the whole
	# width in the floor box, eight lines in a 94-px body, and the eighth's
	# descenders and the seventh's end went under the ENTER cap.
	a.equals(Rect2(backdrop.position, backdrop.size), Rect2(12, 232, 616, 122),
		"At 100% the conclusion's box grows to hold its nine lines")
	a.equals(Rect2(body.position, body.size), Rect2(120, 242, 400, 108),
		"At 100% the conclusion reads in the MEASURE column, every line in the body")

	# 150%: the briefing's seven lines of 18 px need 142 (the time rule has
	# its own page since R4-08); the box grows to hold them (156 with its
	# padding) under the cap, and nothing scrolls.
	dialogue.set_text_scale(1.5)
	dialogue.present(String(briefing.get("speaker", "")), briefing_text)
	a.equals(Rect2(backdrop.position, backdrop.size), Rect2(12, 198, 616, 156),
		"At 150% the briefing's box grows to hold its lines")
	a.equals(Rect2(body.position, body.size), Rect2(114, 208, 502, 142),
		"At 150% the briefing's column has every line")
	a.equals(dialogue.box_top(), 198.0, "box_top() follows the taller box")
	a.equals(body.scroll_active, false, "Under the cap nothing scrolls")
	a.is_true(backdrop.size.y <= panel_script.BOX_CAP, "The box never passes its cap")

	# 125%: the conclusion keeps its measure and grows the box instead.
	dialogue.set_text_scale(1.25)
	dialogue.present(String(conclusion.get("title", "")), conclusion_text)
	a.equals(body.size, Vector2(500, 135), "At 125% the conclusion keeps a MEASURE-wide column, nine lines tall")
	a.equals(backdrop.size.y, 149.0, "...in a box grown to hold it")
	a.equals(body.scroll_active, false, "...without scrolling")

	# Past the cap - a line no chapter has - the box stops at the cap and
	# the body scrolls, with the ▼ paging it down before a press moves on.
	dialogue.set_text_scale(1.5)
	var long_line := ""
	for _n in 14:
		long_line += "A line that goes on for the length of the measure and a little more besides. "
	dialogue.present("MARA", long_line)
	a.equals(backdrop.size.y, panel_script.BOX_CAP, "Past the cap the box is the cap")
	a.equals(body.scroll_active, true, "...and only then does the body scroll")
	a.equals(dialogue.box_top(), 354.0 - panel_script.BOX_CAP, "box_top() at the cap")
	dialogue.set_text_scale(1.0)
	dialogue.dismiss()


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}
