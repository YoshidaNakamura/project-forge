extends SceneTree

## Picture gate for the interface faces.
##
## The HUD, the shift-log line, the recording face, the pause frame and the
## case-board icons are drawn by scripts no test names. This boots the real
## Main, holds one pose still, and compares the 640x360 frame with a reference
## PNG. A SceneTree script has no frame cap, so every wait is real time.
##
## Run:
##   godot --path . --script res://tools/visual_check.gd
##   godot --path . --script res://tools/visual_check.gd -- --update
##   godot --path . --script res://tools/visual_check.gd -- --only=<pose>
##   godot --path . --script res://tools/visual_check.gd -- --update --only=<pose>
##   add `--opening` to pin the opening trial on (batch 77): each pose ends the
##   opening scene as a player's ENTER would, then stages as before.
##
## Opens a real window; it is not headless (the headless renderer draws nothing)
## and is NOT part of the headless suite `tests/run_tests.gd`. The window is
## 640x360, parked in the screen's corner with no focus, content scale
## 640x360, canvas_items, keep, so the viewport image is the game's own pixels.
##
## Check mode prints one `VISUAL <pose> differing_pixels=<n> of 230400` per
## pose (a missing reference prints `VISUAL <pose> reference missing: <path>`
## instead). A pose whose stage did not hold prints
## `VISUAL <pose> stage failed: <what>` and is not captured. Any differing
## pixel fails the pose (limit is zero: every pose is held steady and gave 0
## differing pixels twice in a row). Each failed pose that was captured is
## written to res://build/visual/<pose>.actual.png and that path is printed.
## The last line is `VISUAL_CHECK PASSED: <k> poses` (exit 0) or
## `VISUAL_CHECK FAILED: <names>` (exit 1), names in pose order.
##
## Update mode (`--update`) rewrites res://tests/fixtures/visual/<pose>.png
## and prints `VISUAL <pose> updated <path>`. The last line is
## `VISUAL_CHECK UPDATED: <k> poses` (exit 0). A pose whose stage failed is
## not written; the run then ends `VISUAL_CHECK FAILED: <names>` (exit 1).
## `--only=<pose>` runs one pose. An unknown name prints
## `VISUAL_CHECK FAILED: unknown pose <name>` and exits 1.
##
## Poses, each on its own fresh Main (chapter 1 except dv4_looks), English,
## title dismissed:
##   log_line         one COMMIT on seal_c17; the SHIFT LOG line fully typed,
##                    its record face visible and stamped
##   hud_after_commit that line drained; HUD at 1 action, "Verify seal C-17"
##                    ticked, the pip and duty flashes over
##   shift_log        the shift log open with at least three transcript entries
##                    from real commits
##   recording        the briefing's first page, fully typed, recording face up
##   pause_frame      the pause menu open (open(false)); the tree is unpaused
##                    again on teardown
##   board_icons      the case board open with evidence placed, at least two
##                    EvidenceIcon kinds drawn. seal_c17 is committed first:
##                    a fresh Main has not logged the seal, and the terminal
##                    commits the board step uses require it
##   log_dialogue     Mara questioned; the SHIFT LOG line for dialogue, stamped
##                    with the log face's dialogue corner icon
##   log_image        the camera inspected; the SHIFT LOG line for an image
##                    record, stamped with the image corner icon
##   dv4_looks        chapter 3; DV-4's head lifted toward the player at the
##                    pen glass (creature_presence.gd)
##   step_dust        a boot scuff of deck dust in the player's lamp
##                    (step_dust.gd)
##   hero_coarse      the whole room at establishing zoom, cast drawn coarse
##                    (hero_lod.gd)
##
## What is held still, and why it would otherwise move:
##   RoomLife and AutoLights `steady` — belt, lamps, drips, fans, light
##     flicker and the alarm throb are wall-clock or frame-clock motion.
##     Steady draws their first frame once.
##   Target marker and interest glints — hidden every frame. They pulse.
##   Dust motes and vent steam (CPUParticles2D / GPUParticles2D) — hidden.
##     Their clocks are not resettable to one shared frame.
##   Any room canvas item whose shader reads TIME (the CCTV feed) — hidden.
##     Shader TIME cannot be pinned from this tool.
##   Player and cast sprites — paused on frame 0, physics and presence
##     stopped, so idle blinks and glances cannot advance.
##   Overhead gantry fade — set to the alpha for where the player stands,
##     then its process stopped.
##   Camera — snapped onto the player, jolt cleared, process stopped.
##   Typewriter — the capture waits until the line is no longer revealing.
##   Dialogue continue mark — process stopped and its alpha set to 1, so the
##     sine pulse does not move between runs. The cost preview is not up in
##     any pose here.
##   Recording REC lamp — redrawn once while fmod(seconds, 1) is inside the
##     on window (on while fmod < 0.6), then its process is stopped. The
##     waveform is flat because the line has finished.
##   Log face — left stamped (not writing, progress 1). It does not animate
##     once the line is whole.
##   HUD pip and duty flashes — the capture waits until they are over (700 ms).
##   Controls strip — while it is showing, its deadline is held a minute out
##     so it stays at full strength and the last-second fade never starts.
##   Sound caption, toast, and evidence card — the capture waits until each
##     has left. Panel arrivals (UiMotion.pop, 0.12 s) are given time to
##     finish, then settled at full alpha.
##   Mouse cursor hidden and the glyph watch stopped, so a moving pointer
##     cannot swap keycap art between two runs.
## The room itself stays in frame. Only those room nodes that cannot be held
## are hidden. The HUD, panels and faces are never hidden.

const CapturePose := preload("res://tools/capture_pose.gd")
const TrialSwitch := preload("res://scripts/app/settings_service.gd")

const SAVE_ROOT := "user://saves_visual_check"
const CHAPTER := "res://content/chapter_1.json"
const CHAPTER_3 := "res://content/chapter_3.json"
const REF_DIR := "res://tests/fixtures/visual"
## Under `--opening` the references are the opening-on set (batch 85): the
## room after the scene carries the standing first-step line, so five poses
## differ from the off set by design, and the scene has a pose of its own.
const REF_DIR_OPENING := "res://tests/fixtures/visual_opening"
const OPENING_POSES: Array[String] = ["opening_lines"]
const ACTUAL_DIR := "res://build/visual"
const CANVAS := Vector2i(640, 360)
const PIXEL_COUNT := 230400
const FLASH_WAIT_MS := 800
const LIT_MIN_PIXELS := 3000
const LIT_ROW_LO := 60
const LIT_ROW_HI := 300
const LIT_SUM_MIN := 120
const POSES: Array[String] = [
	"log_line",
	"hud_after_commit",
	"shift_log",
	"recording",
	"pause_frame",
	"board_icons",
	"log_dialogue",
	"log_image",
	"dv4_looks",
	"step_dust",
	"hero_coarse",
]
## Idle sheet: rows S E N W, 14 columns, column 0 the resting breath.
const FACING_ROWS := {"S": 0, "E": 1, "N": 2, "W": 3}
const SHEET_COLUMNS := 14
const SPRITE_OFFSET := Vector2(0, -4)

var main: Node = null
var _update := false
var _only := ""
var _capture_pose := ""
var _pinned_dust: Node2D = null
var _stage_room: Node2D = null
var _stage_camera: Camera2D = null
var _stage_stand_pos := Vector2.INF
var _ref_dir := REF_DIR


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_apply_canvas()
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	InputGlyphs.pad = false
	InputGlyphs.mouse = false
	for arg in OS.get_cmdline_user_args():
		if String(arg) == "--update":
			_update = true
		elif String(arg) == "--opening":
			TrialSwitch.opening_forced = 1
			_ref_dir = REF_DIR_OPENING
		elif String(arg).begins_with("--only="):
			_only = String(arg).trim_prefix("--only=")
	var known := POSES.has(_only) or (TrialSwitch.opening_forced == 1 and OPENING_POSES.has(_only))
	if not _only.is_empty() and not known:
		print("VISUAL_CHECK FAILED: unknown pose %s" % _only)
		quit(1)
		return
	_go()


func _process(_delta: float) -> bool:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_hide_markers()
	return false


func _go() -> void:
	var names: Array[String] = POSES.duplicate()
	if TrialSwitch.opening_forced == 1:
		# With the opening on, a new shift one does not present the recorded
		# briefing (it goes to the shift log), so that pose cannot be staged.
		names.erase("recording")
		print("VISUAL recording not run: the opening replaces the briefing page")
		names.append_array(OPENING_POSES)
	if not _only.is_empty():
		names = [_only]
	var failed: Array[String] = []
	var done := 0
	for pose in names:
		var outcome: String = await _run_pose(pose)
		if outcome == "ok":
			done += 1
		else:
			failed.append(pose)
		_teardown()
	if not failed.is_empty():
		print("VISUAL_CHECK FAILED: %s" % ", ".join(failed))
		quit(1)
		return
	if _update:
		print("VISUAL_CHECK UPDATED: %d poses" % done)
	else:
		print("VISUAL_CHECK PASSED: %d poses" % done)
	quit(0)


# --- one pose -----------------------------------------------------------------

func _run_pose(pose: String) -> String:
	var chapter := CHAPTER
	if pose == "dv4_looks":
		chapter = CHAPTER_3
	_boot(chapter)
	if main == null or main.get("content") == null or (main.get("content") as Dictionary).is_empty():
		print("VISUAL %s stage failed: Main did not boot" % pose)
		return "fail"
	var why := ""
	match pose:
		"log_line":
			why = await _stage_log_line()
		"hud_after_commit":
			why = await _stage_hud_after_commit()
		"shift_log":
			why = await _stage_shift_log()
		"recording":
			why = await _stage_recording()
		"pause_frame":
			why = await _stage_pause()
		"board_icons":
			why = await _stage_board()
		"log_dialogue":
			why = await _stage_log_dialogue()
		"log_image":
			why = await _stage_log_image()
		"dv4_looks":
			why = await _stage_dv4_looks()
		"step_dust":
			why = await _stage_step_dust()
		"hero_coarse":
			why = await _stage_hero_coarse()
		"opening_lines":
			why = await _stage_opening_lines()
		_:
			why = "unknown pose"
	if not why.is_empty():
		print("VISUAL %s stage failed: %s" % [pose, why])
		return "fail"
	await _freeze_for_capture(pose)
	await process_frame
	await process_frame
	var image := _grab()
	if image == null:
		print("VISUAL %s stage failed: no viewport image" % pose)
		return "fail"
	if image.get_width() != CANVAS.x or image.get_height() != CANVAS.y:
		print("%s captured %dx%d, want 640x360" % [pose, image.get_width(), image.get_height()])
		if _update:
			return "fail"
		_save_actual(pose, image)
		print("VISUAL %s differing_pixels=%d of %d" % [pose, PIXEL_COUNT, PIXEL_COUNT])
		return "fail"
	if _update:
		var path := _ref_res(pose)
		_make_dir(_ref_dir)
		var error := image.save_png(ProjectSettings.globalize_path(path))
		if error != OK:
			print("VISUAL %s stage failed: could not write %s" % [pose, path])
			return "fail"
		print("VISUAL %s updated %s" % [pose, path])
		return "ok"
	return _check(pose, image)


func _check(pose: String, image: Image) -> String:
	var res_path := _ref_res(pose)
	var file_path := ProjectSettings.globalize_path(res_path)
	# load_from_file is static and returns an Image (null when the file is
	# missing or unreadable). The instance method that returns Error is load().
	var reference: Image = null
	if FileAccess.file_exists(file_path):
		reference = Image.load_from_file(file_path)
	if reference == null or reference.is_empty():
		_save_actual(pose, image)
		print("VISUAL %s reference missing: %s" % [pose, res_path])
		return "fail"
	var diff := _differing(image, reference)
	print("VISUAL %s differing_pixels=%d of %d" % [pose, diff, PIXEL_COUNT])
	if diff > 0:
		_save_actual(pose, image)
		return "fail"
	return "ok"


func _grab() -> Image:
	var texture := root.get_texture()
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null:
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image


func _room_world_ready() -> bool:
	var room := _room_root()
	if room == null or not room.is_inside_tree():
		return false
	var player := _player()
	if player == null or not player.is_inside_tree():
		return false
	if player.get_parent() != room:
		return false
	var camera := _camera()
	if camera == null or not camera.is_inside_tree():
		return false
	return true


func _room_ready_fail_reason() -> String:
	var room := _room_root()
	var player := _player()
	var camera := _camera()
	var parent_match := false
	if player != null and room != null:
		parent_match = player.get_parent() == room
	return (
		"room not ready (room %s, room_in_tree %s, player %s, player_in_tree %s,"
		+ " parent_match %s, camera %s, camera_in_tree %s)"
		% [
			room != null,
			room != null and room.is_inside_tree(),
			player != null,
			player != null and player.is_inside_tree(),
			parent_match,
			camera != null,
			camera != null and camera.is_inside_tree(),
		]
	)


func _wait_room_ready() -> String:
	var last_why := ""
	for attempt in 3:
		if not await _wait_ms_until(10000, _room_world_ready):
			return _room_ready_fail_reason()
		var room_before := _room_root()
		if room_before == null:
			return "room did not load"
		await create_timer(0.5).timeout
		await process_frame
		await process_frame
		await process_frame
		var room_after := _room_root()
		if room_after == room_before and _room_world_ready():
			return ""
		var after_id := -1
		if room_after != null:
			after_id = room_after.get_instance_id()
		last_why = "room instance changed after load (attempt %d, before %d, after %d)" % [
			attempt, room_before.get_instance_id(), after_id]
	return last_why if not last_why.is_empty() else _room_ready_fail_reason()


func _wait_room_lighting(seconds: float) -> void:
	await create_timer(seconds).timeout
	await process_frame
	await process_frame
	await process_frame


func _check_room_lit() -> String:
	var image := _grab()
	if image == null:
		return "room is not lit (no viewport image)"
	var bright := _bright_pixel_count(image)
	if bright < LIT_MIN_PIXELS:
		return "room is not lit (%d bright pixels)" % bright
	return ""


func _bright_pixel_count(image: Image) -> int:
	var w := image.get_width()
	var h := image.get_height()
	var count := 0
	var y := LIT_ROW_LO
	while y <= LIT_ROW_HI and y < h:
		var x := 0
		while x < w:
			var c := image.get_pixel(x, y)
			var sum := int(c.r * 255.0) + int(c.g * 255.0) + int(c.b * 255.0)
			if sum > LIT_SUM_MIN:
				count += 1
			x += 1
		y += 1
	return count


func _differing(got: Image, reference: Image) -> int:
	if got.get_width() != reference.get_width() or got.get_height() != reference.get_height():
		return PIXEL_COUNT
	got.convert(Image.FORMAT_RGBA8)
	reference.convert(Image.FORMAT_RGBA8)
	var a := got.get_data()
	var b := reference.get_data()
	var pixels := got.get_width() * got.get_height()
	if a.size() != pixels * 4 or a.size() != b.size():
		return PIXEL_COUNT
	var diff := 0
	var i := 0
	while i + 3 < a.size():
		if a[i] != b[i] or a[i + 1] != b[i + 1] or a[i + 2] != b[i + 2] or a[i + 3] != b[i + 3]:
			diff += 1
		i += 4
	return diff


func _save_actual(pose: String, image: Image) -> void:
	_make_dir(ACTUAL_DIR)
	var res_path := "%s/%s.actual.png" % [ACTUAL_DIR, pose]
	var error := image.save_png(ProjectSettings.globalize_path(res_path))
	if error != OK:
		print("could not save %s: %d" % [res_path, error])
		return
	print(res_path)


func _ref_res(pose: String) -> String:
	return "%s/%s.png" % [_ref_dir, pose]


func _make_dir(res_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(res_path))


func _apply_canvas() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(CANVAS)
	root.content_scale_size = CANVAS
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP


# --- staging ------------------------------------------------------------------

func _stage_log_line() -> String:
	var prior := _stage_at_seal_sync()
	if not prior.is_empty():
		return prior
	if not _commit("seal_c17"):
		return "COMMIT on seal_c17 did not start"
	if not await _wait_line(12.0):
		return "SHIFT LOG line did not finish typing"
	await _wait_quiet()
	return _check_log_line()


## The opening scene itself, every line up, held still (batch 85; the b153
## review's open finding: a check that reads visible and highest_line() cannot
## see a line that is not drawn). The title is dismissed and the scene is NOT
## skipped; its clock is stepped by hand to the last line and then stopped.
func _stage_opening_lines() -> String:
	if main == null:
		return "no Main"
	main.call("_dismiss_title")
	if not main.has_method("opening_up") or not main.opening_up():
		return "the opening scene is not up after the title"
	var scene = main.opening
	var lines: Array = main.opening_lines()
	for _i in 600:
		if int(scene.highest_line()) >= lines.size() - 1 or not main.opening_up():
			break
		scene.step(0.1)
	if not main.opening_up():
		return "the opening scene ended before its last line"
	scene.set_process(false)
	if int(scene.highest_line()) != lines.size() - 1:
		return "the last opening line never came up"
	# The newest line's pop and the camera's glance run out before the freeze.
	await _wait_ms_until(1500, func() -> bool: return false)
	if not main.opening_up():
		return "the opening scene did not hold with its clock stopped"
	return ""


func _stage_hud_after_commit() -> String:
	var prior := _stage_at_seal_sync()
	if not prior.is_empty():
		return prior
	if not _commit("seal_c17"):
		return "COMMIT on seal_c17 did not start"
	if not await _wait_line(12.0):
		return "SHIFT LOG line did not finish typing"
	_drain_dialogue()
	await _wait_quiet()
	if not _flashes_over():
		if not await _wait_ms_until(FLASH_WAIT_MS + 400, _flashes_over):
			return "pip or duty flash still running"
	return _check_hud_after()


func _stage_shift_log() -> String:
	_dismiss_title()
	_drain_dialogue()
	# Briefing and the time rule are already two transcript lines. Real commits
	# add the rest. seal_c17, then the terminal, then Mara: the third spend
	# is what the shift log after the alarm holds.
	var commits: Array[String] = ["seal_c17", "cargo_terminal", "mara"]
	for target in commits:
		if not _commit(target):
			return "COMMIT on %s did not start" % target
		_drain_dialogue()
		await _settle_followups()
	if not _transcript_at_least(3):
		return "transcript has %d entries" % _transcript_size()
	var log := main.get("shift_log") as CanvasLayer
	if log == null:
		return "shift log is missing"
	var content: Dictionary = main.get("content")
	log.call("configure", String(content.get("title", "")), main.get("_transcript"), main.call("_log_headings"))
	log.call("open")
	main.call("_sync_player_controls")
	await _wait_panel(log.get_node_or_null("Root") as Control)
	if not log.visible:
		return "shift log is not open"
	return ""


func _stage_recording() -> String:
	_dismiss_title()
	if not await _wait_line(12.0):
		return "briefing line did not finish typing"
	await _wait_quiet()
	var face := _recording_face()
	var dialogue := _dialogue()
	if dialogue == null or not dialogue.visible:
		return "briefing page is not up"
	if face == null or not face.visible:
		return "recording face is not visible"
	if _shown(main.get("title_screen") as Node):
		return "title is still up"
	return ""


func _stage_pause() -> String:
	_dismiss_title()
	_drain_dialogue()
	_stand_at("seal_c17")
	await _after_stand()
	var menu := main.get("pause_menu") as CanvasLayer
	if menu == null:
		return "pause menu is missing"
	menu.call("open", false)
	# Main pauses when the player opens this menu. The menu itself keeps
	# processing. Teardown clears the pause so the next Main is not frozen.
	main.call("_set_paused", true)
	await _wait_panel(menu.get_node_or_null("Root") as Control)
	if not menu.visible:
		return "pause menu is not open"
	return ""


func _stage_board() -> String:
	_dismiss_title()
	_drain_dialogue()
	# board_with_evidence runs on a Main that has already committed the seal.
	# A fresh boot has not, and the terminal will not take the manifest until
	# the seal is logged.
	var chain: Array[String] = [
		"seal_c17", "cargo_terminal", "mara", "surveillance_station", "cargo_terminal",
	]
	for target in chain:
		if not _commit(target):
			return "COMMIT on %s did not start" % target
		_drain_dialogue()
		await _settle_followups()
	var board := main.get("board_ui") as CanvasItem
	if board == null:
		return "case board is missing"
	board.show()
	_place("actor", "command_access")
	_place("sequence", "time_2314")
	_place("sequence", "seal_marks")
	_place("motive", "command_access")
	_add_relation(0)
	_focus_card("actor", "manifest_override")
	main.call("_sync_player_controls")
	await process_frame
	if not board.visible:
		return "case board is not open"
	var kinds := _placed_kinds()
	if kinds.size() < 2:
		return "evidence icon kinds drawn: %s" % (", ".join(kinds) if not kinds.is_empty() else "none")
	return ""


func _stage_log_dialogue() -> String:
	var commits: Array[String] = ["seal_c17", "cargo_terminal", "mara"]
	return await _stage_log_record_kind("dialogue", commits)


func _stage_log_image() -> String:
	var commits: Array[String] = ["seal_c17", "cargo_terminal", "mara", "surveillance_station"]
	return await _stage_log_record_kind("image", commits)


func _stage_log_record_kind(expected_kind: String, commits: Array[String]) -> String:
	_dismiss_title()
	_drain_dialogue()
	for i in range(commits.size()):
		var target := commits[i]
		if not _commit(target):
			return "COMMIT on %s did not start" % target
		var last := i == commits.size() - 1
		if last:
			if not await _wait_line(12.0):
				return "SHIFT LOG line did not finish typing"
			await _wait_quiet()
		else:
			_drain_dialogue()
			await _settle_followups()
	return _check_log_face_kind(expected_kind)


func _stage_dv4_looks() -> String:
	_dismiss_title()
	_drain_dialogue()
	var ready := await _wait_room_ready()
	if not ready.is_empty():
		return ready
	_stand_at("cell_seven")
	var player_at_stand := _player()
	if player_at_stand != null:
		_stage_stand_pos = player_at_stand.global_position
	await process_frame
	var presence := _dv4_presence()
	var dv4 := _dv4_sprite()
	if dv4 == null or presence == null:
		return "DV-4 or Presence is missing"
	presence.set_process(true)
	dv4.play("browse")
	if not await _wait_ms_until(12000, _dv4_look_ready):
		return _dv4_look_fail_reason()
	_pin_dv4_sprite()
	presence.set_process(false)
	_freeze_body()
	_snap_camera()
	await _wait_room_lighting(2.0)
	var lit := _check_room_lit()
	if not lit.is_empty():
		return lit
	return _check_dv4_staged()


func _stage_step_dust() -> String:
	_dismiss_title()
	_drain_dialogue()
	var ready := await _wait_room_ready()
	if not ready.is_empty():
		return ready
	_stand_at("seal_c17")
	_hold_controls()
	_freeze_body()
	_snap_camera()
	var prior := _check_at_seal()
	if not prior.is_empty():
		return prior
	_free_step_dust_nodes()
	var player := _player()
	if player == null:
		return "player is missing"
	if not player.is_inside_tree():
		return "player not in tree before scuff (parent %s)" % player.get_parent()
	player.call("_scuff", true)
	_pinned_dust = _find_step_dust()
	if _pinned_dust == null:
		return "StepDust node is missing"
	_configure_step_dust(_pinned_dust)
	await _wait_room_lighting(2.0)
	var lit := _check_room_lit()
	if not lit.is_empty():
		return lit
	return _check_step_dust_staged()


func _stage_hero_coarse() -> String:
	_dismiss_title()
	_drain_dialogue()
	var ready := await _wait_room_ready()
	if not ready.is_empty():
		return ready
	_stage_room = _room_root()
	_stage_camera = _camera()
	_stand_at("seal_c17")
	_freeze_body()
	_snap_camera()
	await _wait_room_lighting(2.0)
	_apply_hero_coarse_shot()
	await _wait_room_lighting(0.5)
	var camera := _camera()
	if camera != null:
		camera.call("_frame")
		camera.set_process(false)
	var lit := _check_room_lit()
	if not lit.is_empty():
		return lit
	return _check_hero_coarse_staged()


## Stand at seal_c17 with briefing drained and HUD at zero actions, with no
## extra wait; log_line and hud_after_commit continue from here.
func _stage_at_seal_sync() -> String:
	_dismiss_title()
	_drain_dialogue()
	_stand_at("seal_c17")
	_hold_controls()
	_freeze_body()
	_snap_camera()
	return _check_at_seal()


func _check_at_seal() -> String:
	var hud := _hud()
	if hud == null or not hud.visible:
		return "HUD is not visible"
	if int(hud.get("action_count")) != 0:
		return "hud.action_count is %d, want 0" % int(hud.get("action_count"))
	var duties := _duty_text()
	if "[x]" in duties:
		return "a duty is ticked"
	if not ("[ ]" in duties):
		return "duties are not up"
	if _shown(_dialogue()):
		return "dialogue is up"
	return ""


func _check_log_line() -> String:
	var dialogue := _dialogue()
	if dialogue == null or not dialogue.visible:
		return "SHIFT LOG line is not up"
	if bool(dialogue.call("is_revealing")):
		return "SHIFT LOG line is still typing"
	var face := _log_face()
	if face == null or not face.visible:
		return "log face is not visible"
	if bool(face.get("writing")) or float(face.get("progress")) < 1.0:
		return "log face is not stamped"
	return ""


func _check_log_face_kind(expected_kind: String) -> String:
	var why := _check_log_line()
	if not why.is_empty():
		return why
	var face := _log_face()
	if face == null:
		return "log face is missing"
	if String(face.get("kind")) != expected_kind:
		return "log face kind is %s, want %s" % [String(face.get("kind")), expected_kind]
	return ""


func _check_dv4_looks() -> String:
	if not _dv4_look_ready():
		return "DV-4 look pose is not held"
	return ""


func _check_dv4_staged() -> String:
	var why := _check_dv4_looks()
	if not why.is_empty():
		return why
	var player := _player()
	var dv4 := _dv4_sprite()
	if player == null or dv4 == null:
		return "player or DV-4 missing at stage check"
	var dist := player.global_position.distance_to(dv4.global_position)
	if dist > 60.0:
		return "player moved from stand (distance %.1f to DV-4, want <= 60)" % dist
	if _stage_stand_pos != Vector2.INF and player.global_position.distance_to(_stage_stand_pos) > 2.0:
		return "player at %s, stood at %s" % [player.global_position, _stage_stand_pos]
	return ""


func _check_step_dust() -> String:
	if _pinned_dust == null or not is_instance_valid(_pinned_dust):
		return "StepDust node is missing"
	if not _pinned_dust.visible:
		return "StepDust is not visible"
	if not is_equal_approx(float(_pinned_dust.get("_t")), 0.10):
		return "StepDust _t is %s, want 0.10" % str(_pinned_dust.get("_t"))
	if _pinned_dust.is_processing():
		return "StepDust is still processing"
	var room := _room_root()
	if room != null:
		for child in room.get_children():
			if child == _pinned_dust:
				continue
			if _is_step_dust(child):
				return "another StepDust is in the room"
	return ""


func _check_step_dust_staged() -> String:
	var player := _player()
	if player == null:
		return "player is missing at stage check"
	if not player.is_inside_tree():
		return "player not in tree at stage check (parent %s)" % player.get_parent()
	var why := _check_step_dust()
	if not why.is_empty():
		return why
	return ""


func _check_hero_coarse() -> String:
	var hud := _hud()
	if hud == null or not hud.visible:
		return "HUD is not visible"
	var camera := _camera()
	if camera == null:
		return "camera is missing"
	if camera.zoom != Vector2(1.0, 1.0):
		return "camera zoom is %s, want (1, 1)" % str(camera.zoom)
	if HeroLod.material().get_shader_parameter("coarse") != true:
		return "HeroLod coarse is not true"
	return ""


func _check_hero_coarse_staged() -> String:
	var why := _check_hero_coarse()
	if not why.is_empty():
		return why
	var room := _room_root()
	var camera := _camera()
	if _stage_room != null and room != _stage_room:
		return "room instance changed (%d vs %d)" % [_stage_room.get_instance_id(), room.get_instance_id() if room else -1]
	if _stage_camera != null and camera != _stage_camera:
		return "camera instance changed (%d vs %d)" % [
			_stage_camera.get_instance_id(), camera.get_instance_id() if camera else -1]
	return ""


func _check_hud_after() -> String:
	var hud := _hud()
	if hud == null or not hud.visible:
		return "HUD is not visible"
	if int(hud.get("action_count")) != 1:
		return "hud.action_count is %d, want 1" % int(hud.get("action_count"))
	if not ("[x]" in _duty_text()):
		return "duty not ticked"
	if _shown(_dialogue()):
		return "dialogue is up"
	if not _flashes_over():
		return "pip or duty flash still running"
	return ""


func _duty_text() -> String:
	var hud := _hud()
	if hud == null:
		return ""
	var label := hud.get("duty_label") as Label
	if label == null:
		return ""
	return label.text


func _hud() -> CanvasLayer:
	if main == null:
		return null
	return main.get("hud") as CanvasLayer


func _dialogue() -> CanvasItem:
	if main == null:
		return null
	return main.get("dialogue") as CanvasItem


func _shown(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node is CanvasItem:
		return (node as CanvasItem).visible
	if node is CanvasLayer:
		return (node as CanvasLayer).visible
	return false


func _log_face() -> CanvasItem:
	var dialogue := _dialogue()
	if dialogue == null:
		return null
	return dialogue.get_node_or_null("LogFace") as CanvasItem


func _recording_face() -> CanvasItem:
	var dialogue := _dialogue()
	if dialogue == null:
		return null
	return dialogue.get_node_or_null("RecordingFace") as CanvasItem


func _placed_kinds() -> Array[String]:
	var kinds: Array[String] = []
	var board: Node = main.get("board_ui") as Node
	if board == null:
		return kinds
	var state: Variant = board.get("board")
	var defs: Dictionary = board.get("node_definitions")
	var clues: Dictionary = board.get("clue_definitions")
	for node_id in defs.keys():
		var id := String(node_id)
		var placed := false
		if state != null and state.has_method("is_placed"):
			for slot in ["actor", "sequence", "motive"]:
				if bool(state.call("is_placed", slot, id)):
					placed = true
					break
		if not placed:
			continue
		var kind := _kind_of(id, defs, clues)
		if not kind.is_empty() and not kinds.has(kind):
			kinds.append(kind)
	return kinds


func _kind_of(node_id: String, defs: Dictionary, clues: Dictionary) -> String:
	var node: Dictionary = defs.get(node_id, {})
	var clue: Dictionary = clues.get(String(node.get("evidence_id", "")), {})
	var source: Dictionary = clue.get("source", {})
	return EvidenceIcon.kind_for(String(node.get("type", "")), String(source.get("kind", "")))


func _transcript_size() -> int:
	var rows: Variant = main.get("_transcript")
	if rows is Array:
		return (rows as Array).size()
	return 0


func _transcript_at_least(count: int) -> bool:
	return _transcript_size() >= count


# --- boot ----------------------------------------------------------------------

func _boot(chapter_path: String = CHAPTER) -> void:
	_teardown()
	_pinned_dust = null
	_capture_pose = ""
	_stage_room = null
	_stage_camera = null
	_stage_stand_pos = Vector2.INF
	_apply_canvas()
	# load() returns Resource. Narrow it before instantiate().
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		main = null
		return
	main = packed.instantiate()
	main.call("configure_for_test", SAVE_ROOT)
	# SettingsService is a RefCounted stored on Main, not a node in the tree.
	var settings_any: Variant = main.get("settings")
	if settings_any != null and settings_any.has_method("set_language"):
		settings_any.call("set_language", "en")
		if settings_any.has_method("save_settings"):
			settings_any.call("save_settings")
	main.set("chapter_cards", false)
	var saves: Variant = main.get("saves")
	if saves != null:
		saves.call("clear_saves")
	var pinned: Array[String] = [chapter_path]
	main.set("chapter_paths", pinned)
	main.set("chapter_path", chapter_path)
	root.add_child(main)
	if (main.get("content") as Dictionary).is_empty():
		main.call("boot")
	_pin_room()
	_silence_input_watch()
	_hold_controls()


func _teardown() -> void:
	paused = false
	if main == null:
		return
	if is_instance_valid(main):
		var saves: Variant = main.get("saves")
		if saves != null and saves.has_method("clear_saves"):
			saves.call("clear_saves")
		if main.get_parent() == root:
			root.remove_child(main)
		main.free()
	main = null
	_pinned_dust = null
	_capture_pose = ""
	_stage_room = null
	_stage_camera = null
	_stage_stand_pos = Vector2.INF


# --- driving the game the way capture_screenshots does ------------------------

func _commit(target_id: String) -> bool:
	if main == null:
		return false
	var interaction: Variant = main.get("interaction")
	var chapter: Variant = main.get("chapter")
	if interaction == null or chapter == null:
		return false
	if not bool(interaction.call("request_target", target_id, chapter.get("flags"))):
		return false
	var dialogue: Node = main.get("dialogue") as Node
	if dialogue != null:
		dialogue.call("dismiss")
		dialogue.emit_signal("confirmed")
	return true


func _place(slot: String, node_id: String) -> void:
	if not _focus_card(slot, node_id):
		return
	var board: Node = main.get("board_ui") as Node
	if board != null:
		board.call("_accept_current")


func _focus_card(slot: String, node_id: String) -> bool:
	var board: Node = main.get("board_ui") as Node
	if board == null:
		return false
	var order: Array = board.get("focus_order")
	var focus: int = order.find(slot)
	if focus < 0:
		return false
	board.set("focus_index", focus)
	var available: Array = board.call("_offered_nodes", slot) if board.has_method("_offered_nodes") else board.call("_available_nodes")
	var index: int = available.find(node_id)
	if index < 0:
		return false
	board.set("option_index", index)
	board.call("_refresh")
	return true


func _add_relation(index: int) -> void:
	var board: Node = main.get("board_ui") as Node
	if board == null:
		return
	var order: Array = board.get("focus_order")
	var focus: int = order.find("relations")
	if focus < 0:
		return
	board.set("focus_index", focus)
	board.set("option_index", index)
	board.call("_accept_current")


func _dismiss_title() -> void:
	if main != null:
		main.call("_dismiss_title")
		# With the opening trial on, the scene is ended as ENTER ends it.
		# Only under `--opening`: without the flag a pose is left as it was.
		if TrialSwitch.opening_forced == 1 and main.has_method("opening_up") and main.opening_up():
			main.skip_opening()


func _drain_dialogue() -> void:
	for _step in 8:
		var dialogue := _dialogue()
		if dialogue == null or not dialogue.visible:
			return
		dialogue.call("dismiss")
		main.call("_on_dialogue_dismissed")


func _stand_at(target_id: String) -> void:
	var player := _player()
	var room := _room_root()
	if player == null or room == null:
		return
	var anchors: Node = room.get_node_or_null("InteractionAnchors")
	if anchors == null:
		return
	for anchor in anchors.get_children():
		if not anchor.has_meta("target_id"):
			continue
		if String(anchor.get_meta("target_id")) != target_id:
			continue
		var at := (anchor as Node2D).global_position + Vector2(0, 14)
		var cast := CapturePose.cast_at(room, anchor as Node2D)
		if cast != null:
			var pose := CapturePose.beside(player, anchor as Node2D, cast)
			if not pose.is_empty():
				at = pose["position"]
				player.set("_facing", String(pose["face"]))
				player.set("_home_facing", String(pose["face"]))
		player.global_position = at
		_snap_sprite()
		return


func _settle_followups() -> void:
	# A commit can queue the next line (Mara, after the alarm). Dismiss it
	# once it is actually up; a held line's tween is already killed by dismiss.
	for _step in 4:
		await create_timer(0.05).timeout
		var dialogue := _dialogue()
		if dialogue == null or not dialogue.visible:
			continue
		if bool(dialogue.call("is_revealing")):
			await _wait_line(8.0)
		_drain_dialogue()


# --- holding still -------------------------------------------------------------

func _after_stand() -> void:
	_freeze_body()
	_snap_camera()
	await process_frame
	_snap_camera()


func _wait_quiet() -> void:
	_hold_controls()
	await _wait_caption()
	await _wait_toast()
	await _wait_card()
	_hold_controls()


func _wait_line(seconds: float) -> bool:
	return await _wait_ms_until(int(seconds * 1000.0), _line_ready)


func _line_ready() -> bool:
	var dialogue := _dialogue()
	if dialogue == null or not dialogue.visible:
		return false
	return not bool(dialogue.call("is_revealing"))


func _wait_ms_until(ms: int, pred: Callable) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < ms:
		if bool(pred.call()):
			return true
		await create_timer(0.05).timeout
	return bool(pred.call())


func _wait_caption() -> void:
	var start := Time.get_ticks_msec()
	while _caption_up() and Time.get_ticks_msec() - start < 6000:
		await create_timer(0.05).timeout
	if not _caption_up():
		return
	var hud := _hud()
	if hud == null:
		return
	var tween: Variant = hud.get("_caption_tween")
	if tween is Tween and (tween as Tween).is_valid():
		(tween as Tween).kill()
	var label := hud.get("caption_label") as CanvasItem
	if label != null:
		label.modulate.a = 0.0


func _caption_up() -> bool:
	var hud := _hud()
	if hud == null:
		return false
	var label := hud.get("caption_label") as Label
	if label == null or not label.visible or label.text.is_empty():
		return false
	return label.modulate.a > 0.02


func _wait_toast() -> void:
	var start := Time.get_ticks_msec()
	while _toast_up() and Time.get_ticks_msec() - start < 3000:
		await create_timer(0.05).timeout
	var hud := _hud()
	if hud == null:
		return
	var doomed: Array[Node] = []
	for child in hud.get_children():
		if _is_toast(child):
			doomed.append(child)
	for child in doomed:
		child.queue_free()


func _toast_up() -> bool:
	var hud := _hud()
	if hud == null:
		return false
	for child in hud.get_children():
		if _is_toast(child) and (child as CanvasItem).modulate.a > 0.02:
			return true
	return false


func _is_toast(node: Node) -> bool:
	# show_toast adds a Label under the HUD. The authored labels are named.
	if not node is Label:
		return false
	return not ["ActionLabel", "StateLabel", "TargetHint", "DutyLabel", "CaptionLabel"].has(String(node.name))


func _wait_card() -> void:
	var start := Time.get_ticks_msec()
	while _card_up() and Time.get_ticks_msec() - start < 5000:
		await create_timer(0.05).timeout
	var hud := _hud()
	if hud == null:
		return
	var card: Variant = hud.get("_evidence_card")
	if card is Node and is_instance_valid(card) and not bool((card as CanvasItem).visible):
		return
	if card is Node and is_instance_valid(card):
		(card as Node).queue_free()


func _card_up() -> bool:
	var hud := _hud()
	if hud == null:
		return false
	var card: Variant = hud.get("_evidence_card")
	return card is Node and is_instance_valid(card) and bool((card as CanvasItem).visible)


func _flashes_over() -> bool:
	var hud := _hud()
	if hud == null:
		return true
	var now := Time.get_ticks_msec()
	var pip := int(hud.get("pip_flash_msec"))
	if pip > 0 and now - pip < FLASH_WAIT_MS:
		return false
	var flashes: Variant = hud.get("duty_flash_msec")
	if flashes is Dictionary:
		for key in (flashes as Dictionary).keys():
			if now - int((flashes as Dictionary)[key]) < FLASH_WAIT_MS:
				return false
	return true


func _hold_controls() -> void:
	var hud := _hud()
	if hud == null or not ("controls_until_msec" in hud):
		return
	if int(hud.get("controls_until_msec")) > Time.get_ticks_msec():
		hud.set("controls_until_msec", Time.get_ticks_msec() + 60000)
		if hud.has_method("_redraw"):
			hud.call("_redraw")


func _wait_panel(panel: Control) -> void:
	if panel == null:
		await create_timer(0.25).timeout
		return
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 400:
		var running := false
		if panel.has_meta("pop_tween"):
			var tw: Variant = panel.get_meta("pop_tween")
			running = tw is Tween and (tw as Tween).is_valid() and (tw as Tween).is_running()
		if not running and panel.modulate.a >= 0.99:
			break
		await create_timer(0.02).timeout
	UiMotion.settle(panel)
	panel.modulate.a = 1.0


func _freeze_for_capture(pose: String) -> void:
	_capture_pose = pose
	# Settle the 640x360 window before anything is pinned to a frame. A resize
	# after that would redraw the recording face and read the clock again.
	_apply_canvas()
	await process_frame
	_pin_room()
	_freeze_body()
	if pose != "hero_coarse":
		_snap_camera()
	_hold_controls()
	_silence_input_watch()
	InputGlyphs.pad = false
	InputGlyphs.mouse = false
	call_group(InputGlyphs.GROUP, "refresh_glyphs")
	_stop_tweens()
	var dialogue := _dialogue()
	if dialogue != null and dialogue.visible:
		UiMotion.settle(dialogue as Control)
		dialogue.modulate.a = 1.0
	await _freeze_faces(pose)
	_freeze_hud()
	await process_frame
	var canvas := _hud_canvas()
	if canvas != null:
		canvas.set_process(false)
	if pose != "hero_coarse":
		_snap_camera()
	_hide_markers()
	match pose:
		"hero_coarse":
			_apply_hero_coarse_shot()
		"dv4_looks":
			_pin_dv4_sprite()
			var presence := _dv4_presence()
			if presence != null:
				presence.set_process(false)
		"step_dust":
			_pin_step_dust()
		"opening_lines":
			# The box is placed against the figure and the plates: once more,
			# now that the camera and the body are pinned.
			if main.opening_up():
				main.opening.step(0.0)


func _freeze_faces(pose: String) -> void:
	var dialogue: Node = main.get("dialogue") as Node
	var recording := _recording_face()
	if recording != null and recording.visible:
		recording.set("speaking", false)
		await _freeze_lamp(recording)
	var log_face := _log_face()
	if log_face != null and log_face.visible and log_face.has_method("set_state"):
		log_face.call("set_state", false, 1.0, String(log_face.get("kind")))
	if dialogue != null:
		dialogue.set_process(false)
		var keys := dialogue.get_node_or_null("ContinueKeys") as CanvasItem
		if keys != null:
			keys.modulate.a = 1.0
		var cost := dialogue.get_node_or_null("CostPreview") as CanvasItem
		if cost != null and not bool(dialogue.get("awaiting_confirmation")):
			cost.visible = false
	if pose == "recording" and recording != null:
		recording.set_process(false)


func _freeze_lamp(face: CanvasItem) -> void:
	# On for the first 0.6 s of each second. Stop the redraw while a following
	# frame cannot fall outside that window.
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 1200:
		var phase := fmod(Time.get_ticks_msec() / 1000.0, 1.0)
		if phase >= 0.05 and phase <= 0.15:
			break
		await create_timer(0.02).timeout
	face.set_process(false)
	face.queue_redraw()
	await process_frame
	await process_frame


func _freeze_hud() -> void:
	var hud := _hud()
	if hud == null:
		return
	_hold_controls()
	var canvas := _hud_canvas()
	if canvas == null:
		return
	canvas.modulate = Color.WHITE
	_stop_tweens()
	canvas.modulate = Color.WHITE
	canvas.queue_redraw()


func _stop_tweens() -> void:
	for tw in get_processed_tweens():
		tw.kill()


func _hud_canvas() -> CanvasItem:
	var hud := _hud()
	if hud == null:
		return null
	return hud.get_node_or_null("HudCanvas") as CanvasItem


func _pin_room() -> void:
	if main == null or not is_instance_valid(main):
		return
	var room := _room_root()
	if room != null:
		var life: Node = room.get_node_or_null("RoomLife")
		if life != null:
			life.set("steady", true)
		var lights: Node = room.get_node_or_null("AutoLights")
		if lights != null:
			lights.set("steady", true)
		_freeze_tree(room)
	var pointer: Variant = main.get("_objective_pointer")
	if pointer != null and is_instance_valid(pointer):
		pointer.set("steady", true)
	_hide_markers()


func _hide_markers() -> void:
	if main == null or not is_instance_valid(main):
		return
	var marker: Variant = main.get("_target_marker")
	if marker != null and is_instance_valid(marker):
		(marker as CanvasItem).visible = false
	var glints: Variant = main.get("_glints")
	if glints is Dictionary:
		for glint in (glints as Dictionary).values():
			if is_instance_valid(glint):
				(glint as CanvasItem).visible = false
				(glint as Node).set_process(false)


func _freeze_tree(node: Node) -> void:
	if node is AnimatedSprite2D:
		var anim := node as AnimatedSprite2D
		anim.pause()
		if _capture_pose == "dv4_looks" and String(node.name) == "DV4":
			anim.frame_progress = 0.0
		else:
			anim.frame = 0
			anim.frame_progress = 0.0
	if node is CPUParticles2D or node is GPUParticles2D:
		(node as CanvasItem).visible = false
	var script_path := ""
	# get_script() returns Variant, not Script.
	var attached := node.get_script() as Script
	if attached != null:
		script_path = attached.resource_path
	if script_path.ends_with("overhead_fade.gd"):
		var faded := 0.35 if bool(node.call("covers_player")) else 1.0
		(node as CanvasItem).modulate.a = faded
		node.set_process(false)
	elif script_path.ends_with("npc_presence.gd") or script_path.ends_with("creature_presence.gd"):
		node.set_process(false)
	elif script_path.ends_with("step_dust.gd"):
		node.set_process(false)
		if _capture_pose != "step_dust":
			(node as CanvasItem).visible = false
	elif script_path.ends_with("time_pulse.gd"):
		node.set_process(false)
		(node as CanvasItem).visible = false
	if node is CanvasItem:
		var mat := (node as CanvasItem).material
		if mat is ShaderMaterial:
			var shader := (mat as ShaderMaterial).shader
			if shader != null and shader.code.find("TIME") >= 0:
				(node as CanvasItem).visible = false
	for child in node.get_children():
		_freeze_tree(child)


func _freeze_body() -> void:
	var player := _player()
	if player == null:
		return
	player.set("velocity", Vector2.ZERO)
	player.set_physics_process(false)
	player.set_process(false)
	_snap_sprite()
	var facing := String(player.get("_facing"))
	var row := int(FACING_ROWS.get(facing, 0))
	var sprite := player.get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		sprite.frame = row * SHEET_COLUMNS


func _snap_sprite() -> void:
	var player := _player()
	if player == null:
		return
	var sprite := player.get_node_or_null("Sprite2D") as Node2D
	if sprite == null:
		return
	sprite.global_position = (player.global_position * 2.0).round() / 2.0 + SPRITE_OFFSET


func _snap_camera() -> void:
	var camera := _camera()
	if camera == null:
		return
	camera.set("jolt", Vector2.ZERO)
	camera.set("_kick", Vector2.ZERO)
	camera.set("_kick_frames", 0)
	if camera.has_method("snap_to_target"):
		camera.call("snap_to_target")
	camera.set_process(false)


func _silence_input_watch() -> void:
	if main == null or not is_instance_valid(main):
		return
	var watch := main.get_node_or_null("InputDeviceWatch")
	if watch != null:
		watch.set_process(false)
		watch.set_process_input(false)


func _player() -> CharacterBody2D:
	if main == null:
		return null
	return main.get("player") as CharacterBody2D


func _room_root() -> Node2D:
	if main == null:
		return null
	var room: Node = main.get("room") as Node
	if room == null or room.get_child_count() == 0:
		return null
	return room.get_child(0) as Node2D


func _camera() -> Camera2D:
	var player := _player()
	if player == null or player.get_parent() == null:
		return null
	return player.get_parent().get_node_or_null("Camera2D") as Camera2D


func _dv4_sprite() -> AnimatedSprite2D:
	var room := _room_root()
	if room == null:
		return null
	return room.get_node_or_null("DV4") as AnimatedSprite2D


func _dv4_presence() -> Node:
	var dv4 := _dv4_sprite()
	if dv4 == null:
		return null
	return dv4.get_node_or_null("Presence")


func _dv4_look_fail_reason() -> String:
	var player := _player()
	var dv4 := _dv4_sprite()
	var presence := _dv4_presence()
	var dist := -1.0
	if player != null and dv4 != null:
		dist = player.global_position.distance_to(dv4.global_position)
	var looking := "?"
	if presence != null:
		looking = str(bool(presence.call("is_looking")))
	var anim := "?"
	var frame := -1
	if dv4 != null:
		anim = String(dv4.animation)
		frame = dv4.frame
	return "DV-4 did not lift its head (distance %.1f, looking %s, anim %s, frame %d)" % [
		dist, looking, anim, frame]


func _dv4_look_ready() -> bool:
	var presence := _dv4_presence()
	var dv4 := _dv4_sprite()
	if presence == null or dv4 == null or dv4.sprite_frames == null:
		return false
	if not bool(presence.call("is_looking")):
		return false
	if String(dv4.animation) != "look":
		return false
	var count := dv4.sprite_frames.get_frame_count("look")
	return dv4.frame >= count - 1


func _pin_dv4_sprite() -> void:
	var dv4 := _dv4_sprite()
	if dv4 == null or dv4.sprite_frames == null:
		return
	var count := dv4.sprite_frames.get_frame_count("look")
	dv4.pause()
	dv4.animation = "look"
	dv4.frame = count - 1
	dv4.frame_progress = 0.0


func _is_step_dust(node: Node) -> bool:
	var attached := node.get_script() as Script
	if attached == null:
		return false
	return String(attached.resource_path).ends_with("step_dust.gd")


func _find_step_dust() -> Node2D:
	var room := _room_root()
	if room == null:
		return null
	for child in room.get_children():
		if _is_step_dust(child):
			return child as Node2D
	return null


func _free_step_dust_nodes() -> void:
	var room := _room_root()
	if room == null:
		return
	var doomed: Array[Node] = []
	for child in room.get_children():
		if _is_step_dust(child):
			doomed.append(child)
	for node in doomed:
		node.free()


func _configure_step_dust(dust: Node2D) -> void:
	dust.set("_t", 0.10)
	dust.set_process(false)
	dust.visible = true
	dust.queue_redraw()


func _pin_step_dust() -> void:
	if _pinned_dust == null or not is_instance_valid(_pinned_dust):
		_pinned_dust = _find_step_dust()
	if _pinned_dust != null:
		_configure_step_dust(_pinned_dust)


func _apply_hero_coarse_shot() -> void:
	var camera := _camera()
	if camera == null:
		return
	camera.set("jolt", Vector2.ZERO)
	camera.set("_kick", Vector2.ZERO)
	camera.set("_kick_frames", 0)
	camera.set("_establish", 0.0)
	camera.call("_frame")
	camera.set_process(false)
