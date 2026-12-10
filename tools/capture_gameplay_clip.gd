extends SceneTree

## T32: a 40-60 s clip of the REAL game, English, 1280x720, recorded by
## Godot's Movie Maker. One unbroken run of the web demo's shift one:
## into the bay, walk to seal C-17, COMMIT, NEW EVIDENCE, open the case board,
## pin two cards, FILE tab, pick the conclusion, the REPORT FILED stamp, and
## the demo end card with an FS1 code. Nothing is drawn on top of the game.
##
## Run (repo folder; Asus/HP use the Godot exe, Windows paths work the same).
## Make the folder first: Godot opens the .avi before this script runs, and a
## missing folder records nothing (the script then fails: no .avi). Hands off
## the mouse and keys while it records: a real pointer over the window feeds
## hover into the board and the report.
## Windows PowerShell 5.1 ($Godot = the Godot 4.7.1 exe, as in release_gates.ps1):
##   New-Item -ItemType Directory -Force build\gameplay_clip | Out-Null
##   & $Godot --path . --resolution 1280x720 --audio-driver Dummy --fixed-fps 30 --write-movie build/gameplay_clip/clip.avi --script res://tools/capture_gameplay_clip.gd
##   ffmpeg -y -i build/gameplay_clip/clip.avi -c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart build/gameplay_clip/clip.mp4
## Linux: the same, with mkdir -p build/gameplay_clip and the Linux Godot.
## Add ` -- --frames` at the end to also save every 15th frame as PNG in
## build/gameplay_clip/frames/ (pacing check). With game audio: drop
## --audio-driver Dummy (Movie Maker writes the mix into the .avi).
##
## Prints CLIP_BEAT <name> <frame> as each beat starts and
## CLIP_DONE <frames> <seconds> at the end; exit code 1 if a beat never
## happened (CLIP_FAIL lines say which), so a broken clip is never shipped.
##
## Input is driven like tools/playtest_run.gd: real key events (E, ENTER, B,
## arrows) through Input.parse_input_event and the move_* actions. Two steps
## go through the game's own code instead of keys, as capture_trailer_video.gd
## does: the rest of shift one's evidence is gathered off camera between the
## first find and the board (the clip would otherwise run minutes), and the
## two pinned cards are picked through the board's own focus + accept.
## The end card shows FS1-CLIP-DEMO (T32b): shaped like a code and drawn on
## the card's large code line, but the game's decoder refuses it, so no
## viewer can send it as a finish, and the form checker refuses it by name
## (tools/check_completion_code.py SAMPLE_CODES; tests/test_clip_sample_code.gd).
## progress.json would never keep it, so it is set straight into the clip's
## own throwaway progress record just before the filing.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

const FPS := 30
const SAVE_ROOT := "user://saves_gameplay_clip"
const OUT_DIR := "res://build/gameplay_clip"
const SAMPLE_CODE := "FS1-CLIP-DEMO"
const TARGET := "seal_c17"
## Hard stop: a beat that never comes ends the clip as a failure.
const MAX_FRAMES := 75 * FPS

var main
var _frame := 0
var _step := 0
var _step_frame := 0
var _hold := 0
var _beats: Array = []
var _failures: Array[String] = []
var _frames_dir := ""
var _pins := 0
var _pin_plan: Array = []
var _report_down_at := -1
var _last_frame_usec := 0
var _code_kept := false


func _initialize() -> void:
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	TranslationServer.set_locale("en")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	if OS.get_cmdline_user_args().has("--frames"):
		_frames_dir = OUT_DIR + "/frames"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_frames_dir))
	# The web demo's shift one, no opening scene: the clip starts in the bay.
	SettingsService.demo_forced = 1
	SettingsService.opening_forced = 0
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	main.configure_for_test(SAVE_ROOT)
	main.settings.set_language("en")
	main.settings.save_settings()
	main.saves.clear_saves()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.add_child(main)
	if main.content.is_empty():
		main.boot()


## Movie Maker renders exactly one frame per main-loop iteration, so every
## wait here is counted in frames (30 = one second of clip). The game also
## times some things on the wall clock (typewriters, the report's key
## guards, a card's dismiss hold); on a fast GPU Movie Maker would run many
## times faster than real time and those would stretch into extra frames.
## So no frame is let go sooner than 1/FPS of wall time after the last:
## the clip plays at the pace a player sees, on any machine.
func _process(_delta: float) -> bool:
	_frame += 1
	var now := Time.get_ticks_usec()
	var wait_usec := int(1000000.0 / FPS) - (now - _last_frame_usec)
	if _last_frame_usec > 0 and wait_usec > 0:
		OS.delay_usec(wait_usec)
	_last_frame_usec = Time.get_ticks_usec()
	if not _frames_dir.is_empty() and _frame % 15 == 0:
		var texture := root.get_texture()
		if texture != null and texture.get_image() != null:
			texture.get_image().save_png("%s/%04d.png" % [_frames_dir, _frame])
	if _frame > MAX_FRAMES:
		_failures.append("ran past %d s at step %d" % [MAX_FRAMES / FPS, _step])
		return _finish()
	if _hold > 0:
		_hold -= 1
		return false
	_step_frame += 1
	return _run_step()


func _next(hold_seconds: float = 0.0) -> void:
	_step += 1
	_step_frame = 0
	_hold = int(round(hold_seconds * FPS))


func _beat(name: String) -> void:
	_beats.append({"name": name, "frame": _frame})
	print("CLIP_BEAT %s %d" % [name, _frame])


func _fail(why: String) -> bool:
	_failures.append(why)
	return _finish()


func _run_step() -> bool:
	match _step:
		0:
			# The title for a breath, then into the shift.
			if main.title_screen == null or not main.title_screen.visible:
				return false
			_beat("title")
			_next(1.5)
		1:
			main._dismiss_title()
			_next(0.5)
		2:
			# The briefing: first card read, the rest passed on ENTER.
			if main.dialogue != null and main.dialogue.visible:
				if _step_frame == 1:
					_beat("briefing")
				_tap_code(KEY_ENTER)
				_hold = int((2.2 if _step_frame < 5 else 1.0) * FPS)
				return false
			if not main._dialogue_queue.is_empty():
				main._on_dialogue_dismissed()
				return false
			_beat("bay")
			_next(1.0)
		3:
			# Walk to the seal on the move keys until it is the one in reach.
			if _step_frame == 1:
				_beat("walk")
			if String(main._focused_target) == TARGET:
				_release_movement()
				_next(0.8)
				return false
			if _step_frame > 12 * FPS:
				_release_movement()
				return _fail("never reached %s on foot" % TARGET)
			_steer_toward(TARGET)
		4:
			# E: the COMMIT question, with the cost pip, read for a moment.
			_tap_physical(KEY_E)
			_next(0.3)
		5:
			if main.dialogue == null or not main.dialogue.visible:
				if _step_frame > 2 * FPS:
					return _fail("E at %s opened no COMMIT question" % TARGET)
				return false
			_beat("commit_question")
			_next(2.5)
		6:
			_tap_code(KEY_ENTER)
			_beat("commit")
			_next(0.2)
		7:
			# NEW EVIDENCE and the log line that follows the find.
			if not main.chapter.applied_interactions.has(_interaction_id(TARGET)) and _step_frame < 2 * FPS:
				return false
			if not main.chapter.applied_interactions.has(_interaction_id(TARGET)):
				return _fail("ENTER did not commit %s" % TARGET)
			_beat("new_evidence")
			_next(3.0)
		8:
			# The find's own lines, each given time to be read.
			if main.dialogue != null and main.dialogue.visible:
				_tap_code(KEY_ENTER)
				_hold = int(2.0 * FPS)
				return false
			if not main._dialogue_queue.is_empty():
				if _step_frame > 6 * FPS:
					return _fail("the find's lines never drained")
				main._on_dialogue_dismissed()
				return false
			_next(0.8)
		9:
			_step = 10
		10:
			_tap_physical(KEY_B)
			_next(0.3)
		11:
			if main.board_ui == null or not main.board_ui.visible:
				if _step_frame > 2 * FPS:
					return _fail("B opened no case board")
				return false
			# Off camera, under the board: the rest of shift one's evidence (see
			# the header). The toasts and log lines it makes are dropped, so the
			# room never flashes another find.
			_work_the_shift()
			_drain_dialogue()
			main._toast_pending = ""
			_clear_toasts()
			if main.board_ui.has_method("_refresh"):
				main.board_ui._refresh()
			_beat("board")
			_pin_plan = _plan_pins(2)
			if _pin_plan.size() < 2:
				return _fail("fewer than 2 cards to pin (%d)" % _pin_plan.size())
			_next(2.0)
		12:
			# Two cards pinned through the board's own focus and accept.
			var pin: Dictionary = _pin_plan[_pins]
			if _focus_card(String(pin["slot"]), String(pin["node"])):
				_beat("pin_%d" % (_pins + 1))
				_hold = int(0.9 * FPS)
				_step = 13
				_step_frame = 0
			else:
				return _fail("could not focus %s in %s" % [pin["node"], pin["slot"]])
		13:
			main.board_ui._accept_current()
			_pins += 1
			if _pins < 2:
				_step = 12
				_hold = int(1.6 * FPS)
				return false
			_next(2.0)
		14:
			# The rest of the case to every slot's minimum, then FILE.
			_fill_board()
			if main.board_ui.has_method("_refresh"):
				main.board_ui._refresh()
			_next(1.0)
		15:
			var tabs: int = main.board_ui.focus_order.size()
			var to_go: int = posmod(main.board_ui.focus_order.find("report") - int(main.board_ui.focus_index), tabs)
			if to_go > 0:
				_tap_code(KEY_RIGHT)
				_hold = int(0.45 * FPS)
				return false
			_beat("file_tab")
			_next(2.0)
		16:
			_tap_code(KEY_ENTER)
			_next(0.3)
		17:
			if main.report_ui == null or not main.report_ui.visible:
				if _step_frame > 2 * FPS:
					return _fail("ENTER on FILE opened no report")
				return false
			_beat("report")
			_next(1.5)
		18:
			# DOWN to the conclusion the evidence holds up.
			var want: String = _hypothesis(true)
			if String(main.report_ui._selected_id()) != want:
				if _step_frame > 10 * FPS:
					return _fail("DOWN never reached %s" % want)
				_tap_code(KEY_DOWN)
				_hold = int(0.6 * FPS)
				return false
			_beat("conclusion")
			_next(2.0)
		19:
			# The sample code is kept now, so the end card shows it.
			if not _code_kept and main.progress != null:
				# record_shift_one_code() refuses a code that does not decode,
				# which is the point of this one: set it directly.
				main.progress.set("_shift_one_code", SAMPLE_CODE)
				main.progress.set("_last_shift_one_code", SAMPLE_CODE)
				_code_kept = true
			if not _report_ready():
				return false
			_tap_code(KEY_ENTER)
			_next(0.2)
		20:
			if not bool(main.report_ui.armed()):
				if _step_frame > 2 * FPS:
					return _fail("the first ENTER did not arm the filing")
				return false
			_report_down_at = Time.get_ticks_msec()
			_next(0.8)
		21:
			# The filing press waits the report's own settle, on its clock.
			if Time.get_ticks_msec() - _report_down_at < int(main.report_ui.ARM_SETTLE_MS) + 40:
				return false
			_tap_code(KEY_ENTER)
			_next(0.0)
		22:
			if main.report_ui != null and main.report_ui.visible:
				if main.report_ui.has_method("filed") and bool(main.report_ui.filed()) and not _has_beat("report_filed"):
					_beat("report_filed")
				if _step_frame > 6 * FPS:
					return _fail("the report never went down after filing")
				return false
			if not main.chapter.flags.has("report_submitted"):
				return _fail("the second ENTER did not file the report")
			if not _has_beat("report_filed"):
				_failures.append("the FILED stamp was never seen")
			_next(0.0)
		23:
			# On to the demo's end card, its words all out.
			var up: bool = bool(main._demo_end_up) and main.dialogue != null and main.dialogue.visible \
				and main.dialogue.ceremony_keys_shown()
			if not up:
				if _step_frame > 15 * FPS:
					return _fail("the demo end card never came up")
				if main.dialogue != null and main.dialogue.visible and not bool(main._demo_end_up) \
						and _step_frame % int(2.0 * FPS) == 0:
					_tap_code(KEY_ENTER)
				elif (main.dialogue == null or not main.dialogue.visible) and not main._dialogue_queue.is_empty():
					main._on_dialogue_dismissed()
				return false
			var body := String(main.dialogue.body_label.text)
			if not body.contains(SAMPLE_CODE):
				_failures.append("the end card does not show %s" % SAMPLE_CODE)
			_beat("end_card")
			_next(4.5)
		24:
			return _finish()
	return false


func _finish() -> bool:
	_release_movement()
	var seconds := float(_frame) / FPS
	var movie := _movie_path()
	if movie.is_empty():
		_failures.append("no --write-movie on the command line")
	elif not FileAccess.file_exists(movie) or FileAccess.get_file_as_bytes(movie).size() < 1024:
		_failures.append("no movie written at %s (does its folder exist?)" % movie)
	if seconds < 40.0 or seconds > 60.0:
		_failures.append("clip is %.1f s, wanted 40-60 s" % seconds)
	var path := "%s/beats.json" % OUT_DIR
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"fps": FPS, "frames": _frame, "beats": _beats, "failures": _failures}, "\t"))
		file.close()
	if main != null and main.saves != null:
		main.saves.clear_saves()
	if main != null and main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	for failure in _failures:
		print("CLIP_FAIL " + failure)
	print("CLIP_DONE %d %.1f" % [_frame, seconds])
	quit(1 if not _failures.is_empty() else 0)
	return true


## The --write-movie path Godot is recording to (relative = project folder).
func _movie_path() -> String:
	var path := Engine.get_write_movie_path()
	if path.is_empty():
		return ""
	return path if path.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(path)


## The HUD's toasts already on screen go at once.
func _clear_toasts() -> void:
	if main.hud == null:
		return
	for child in main.hud.get_children():
		if child is Label and String((child as Label).text) != "" and child.name.begins_with("@Label"):
			child.queue_free()


func _has_beat(name: String) -> bool:
	for beat in _beats:
		if String((beat as Dictionary)["name"]) == name:
			return true
	return false


func _report_ready() -> bool:
	# The report takes no key in its first moments (report_panel.OPEN_GUARD_MS).
	var opened := int(main.report_ui.get("_opened_msec"))
	return Time.get_ticks_msec() - opened >= int(main.report_ui.OPEN_GUARD_MS) + 50 \
		and bool(main.report_ui.can_file())


# --- walking ---------------------------------------------------------------

func _anchor(target_id: String) -> Node2D:
	if main.room == null or main.room.get_child_count() == 0:
		return null
	var anchors: Node = main.room.get_child(0).get_node_or_null("InteractionAnchors")
	if anchors == null:
		return null
	for anchor in anchors.get_children():
		if String(anchor.get_meta("target_id", "")) == target_id:
			return anchor as Node2D
	return null


## One axis at a time, the longer one first, the way a player walks a grid
## of crates: never both keys at once, so the walk reads as walking.
func _steer_toward(target_id: String) -> void:
	var anchor := _anchor(target_id)
	if anchor == null or main.player == null:
		return
	var delta: Vector2 = anchor.global_position + Vector2(0, 14) - main.player.global_position
	var want := ""
	if absf(delta.x) > 3.0 and absf(delta.x) >= absf(delta.y):
		want = "move_right" if delta.x > 0 else "move_left"
	elif absf(delta.y) > 3.0:
		want = "move_down" if delta.y > 0 else "move_up"
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		if action == want:
			if not Input.is_action_pressed(action):
				Input.action_press(action)
		elif Input.is_action_pressed(action):
			Input.action_release(action)


func _release_movement() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)


# --- the shift and the board (as tools/playtest_run.gd) ---------------------

func _interaction_id(target_id: String) -> String:
	for item in main.content.get("interactions", []):
		var action: Dictionary = item
		if String(action.get("target_id", action.get("target", ""))) == target_id:
			return String(action.get("id", ""))
	return target_id


func _work_the_shift() -> void:
	for _pass in 24:
		var moved := false
		for item in main.content.get("interactions", []):
			var action: Dictionary = item
			if String(action.get("id", "")) in main.chapter.applied_interactions:
				continue
			if String(action.get("id", "")) == "submit_report":
				continue
			if not main.interaction.conditions_met(action, main.chapter.flags):
				continue
			main.commit_interaction(InteractionResult.from_content(action))
			moved = true
			break
		if not moved:
			return


func _drain_dialogue() -> void:
	for _i in 16:
		if main.dialogue != null and main.dialogue.visible:
			main.dialogue.dismiss()
			main._on_dialogue_dismissed()
		elif not main._dialogue_queue.is_empty():
			main._on_dialogue_dismissed()
		else:
			return


## The first `count` (slot, card) pairs the board would count, in its own
## slot order: a card goes only to a slot its clue names (as _fill_board),
## so neither pin reads "Pinned, not counted".
func _plan_pins(count: int) -> Array:
	var plan: Array = []
	for slot_id in main.board_ui.focus_order:
		if slot_id in ["relations", "report"]:
			continue
		var offered: Array = main.board_ui._offered_nodes(slot_id)
		for node in main.content.get("board", {}).get("nodes", []):
			var node_def: Dictionary = node
			var node_id := String(node_def.get("id", ""))
			var evidence_id := String(node_def.get("evidence_id", ""))
			if evidence_id.is_empty() or not offered.has(node_id):
				continue
			if not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			plan.append({"slot": slot_id, "node": node_id})
			break
		if plan.size() >= count:
			break
	return plan


func _focus_card(slot: String, node_id: String) -> bool:
	var focus: int = main.board_ui.focus_order.find(slot)
	if focus < 0:
		return false
	main.board_ui.focus_index = focus
	var available: Array = main.board_ui._offered_nodes(slot)
	var index: int = available.find(node_id)
	if index < 0:
		return false
	main.board_ui.option_index = index
	main.board_ui._refresh()
	return true


func _fill_board() -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var accepts: Array = (slot as Dictionary).get("accepts", [])
		var minimum := int((slot as Dictionary).get("minimum", 0))
		var counted := int(main.board.placed_in(slot_id).size()) if main.board.has_method("placed_in") else 0
		for node in main.content.get("board", {}).get("nodes", []):
			if counted >= minimum:
				break
			var node_def: Dictionary = node
			var evidence_id := String(node_def.get("evidence_id", ""))
			if not accepts.has(String(node_def.get("type", ""))) or evidence_id.is_empty():
				continue
			if not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			if main.board.place_node(slot_id, String(node_def.get("id", ""))):
				counted += 1


func _hypothesis(canonical: bool) -> String:
	var fallback := ""
	for entry in main.content.get("reports", []):
		var report: Dictionary = entry
		if bool(report.get("is_canonical", false)) == canonical:
			return String(report.get("id", ""))
		fallback = String(report.get("id", ""))
	return fallback


# --- keys (as tools/playtest_run.gd) ----------------------------------------

func _tap_code(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)


func _tap_physical(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
