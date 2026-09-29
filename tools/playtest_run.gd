extends SceneTree

## The pre-publish certification: one full run, rendered.
##
## Headless tests prove the rules; the capture tool proves single screens.
## This probe plays an entire run - all three shifts to the good ending -
## in a real window, so every draw layer (board columns, filing cards,
## ceremony, toasts, fades) renders across every chapter's real states.
## It fails loudly if any milestone does not appear, and saves a shot of
## each so the run can be reviewed like a filmstrip.
##
## Run:  godot --path . --script res://tools/playtest_run.gd
##       add `-- --pad` to play the same run on a gamepad: every key the
##       run presses is sent as the pad button that stands for it.
## Out:  build/run_cert/*.png and RUN_CERT lines; RUN_CERT PASSED at end.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")

const OUT := "res://build/run_cert"
const SETTLE := 24

var main
var _failures: Array[String] = []
var _stage := 0
var _wait := 0
var _chapter := 0
var _shot_index := 0
var _walkout := 0
var _pad := false

## Keyboard key -> the pad button a pad player presses for it.
const PAD_FOR_KEY := {
	KEY_ENTER: JOY_BUTTON_A,
	KEY_ESCAPE: JOY_BUTTON_B,
	KEY_B: JOY_BUTTON_Y,
	KEY_L: JOY_BUTTON_X,
	KEY_RIGHT: JOY_BUTTON_DPAD_RIGHT,
	KEY_LEFT: JOY_BUTTON_DPAD_LEFT,
	KEY_UP: JOY_BUTTON_DPAD_UP,
	KEY_DOWN: JOY_BUTTON_DPAD_DOWN,
}


func _initialize() -> void:
	# Parked in the screen's far corner with no focus: renders fully, stays out
	# of the way of whoever is working at this machine (founder's request).
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(
		DisplayServer.screen_get_position() + DisplayServer.screen_get_size() - Vector2i(6, 6)
	)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_pad = OS.get_cmdline_user_args().has("--pad")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	main.configure_for_test("user://saves_run_cert")
	main.saves.clear_saves()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.add_child(main)
	if main.content.is_empty():
		main.boot()


## Frame-driven so tweens, typewriters, particles and fades really run
## between milestones. Each stage settles, checks, shoots, moves on.
func _process(_delta: float) -> bool:
	_wait += 1
	if _wait < SETTLE:
		return false
	_wait = 0
	match _stage:
		0:
			_check(main.title_screen != null and main.title_screen.visible, "title visible at boot")
			_shot("title")
			main._dismiss_title()
		1:
			if main.dialogue != null and main.dialogue.visible:
				_tap_code(KEY_ENTER)
				_wait = SETTLE - 6
				return false
			if not main._dialogue_queue.is_empty():
				main._on_dialogue_dismissed()
				_wait = SETTLE - 6
				return false
			_check(main.dialogue == null or not main.dialogue.visible, "chapter %d briefing drains" % (_chapter + 1))
			_shot("ch%d_room" % (_chapter + 1))
			_tap_physical(KEY_B)
		2:
			_check(main.board_ui != null and main.board_ui.visible, "chapter %d board opens on B" % (_chapter + 1))
			_tap_code(KEY_RIGHT)
			_tap_code(KEY_DOWN)
		3:
			_shot("ch%d_board" % (_chapter + 1))
			_tap_code(KEY_ESCAPE)
		4:
			_check(main.board_ui == null or not main.board_ui.visible, "chapter %d board closes on ESC" % (_chapter + 1))
			_work_the_shift()
			main._record_pillar(_hypothesis(true))
			var report_action: Dictionary = main._find_interaction("submit_report")
			if report_action.is_empty():
				_check(false, "chapter %d has a submit_report interaction" % (_chapter + 1))
			else:
				main.commit_interaction(InteractionResult.from_content(report_action))
			if main.advance_to_next_chapter():
				_chapter += 1
				_stage = 1
				_wait = SETTLE - 12  # catch the save toast while it still shows
				_shot("ch%d_advance_toast" % (_chapter + 1))
				return false
			# Last shift: the walk-out happens in stage 5, one dismissal per
			# tick, because the closing cards present themselves deferred.
		5:
			if main.final_choice != null and main.final_choice.visible:
				# A player reads the decision before pressing: the panel takes
				# no key in its first moments (final_choice.OPEN_GUARD_MS).
				if Time.get_ticks_msec() - int(main.final_choice.get("_opened_msec")) < int(main.final_choice.OPEN_GUARD_MS) + 50:
					_wait = SETTLE - 6
					return false
			elif (main.dialogue != null and main.dialogue.visible) or not main._dialogue_queue.is_empty() or not main._chapter_end_shown or not main._ending_offered:
				_walkout += 1
				if _walkout > 60:
					_check(false, "run ends at the final choice")
					_stage = 9
					return false
				if main.dialogue != null and main.dialogue.visible:
					_tap_code(KEY_ENTER)
				else:
					# A raw commit fills the queue without a presenter kick; in
					# real play the confirm dialog's dismissal is that kick.
					main._on_dialogue_dismissed()
				_wait = SETTLE - 6
				return false
			_check(main.final_choice != null and main.final_choice.visible, "run ends at the final choice")
			_shot("final_choice")
			var good := -1
			for i in main.final_choice.choices.size():
				var probe: Dictionary = main.endings.resolve(
					main.pillars, String((main.final_choice.choices[i] as Dictionary)["id"])
				)
				if probe.get("ok", false) and bool(probe.get("is_good", false)):
					good = i
			_check(good >= 0, "a clean record offers the good ending")
			main.final_choice.index = maxi(good, 0)
			_tap_code(KEY_ENTER)
		6:
			_check(not main._ending.is_empty(), "committing resolves an ending")
			_check(bool(main._ending.get("is_good", false)), "the resolved ending is the good one")
			_check(main.dialogue != null and main.dialogue.visible, "the ending starts playing")
			_shot("ending_ceremony")
			_tap_code(KEY_ENTER)
		7:
			_tap_code(KEY_ENTER)
		8:
			var body := "" if main.dialogue == null or main.dialogue.body_label == null else String(main.dialogue.body_label.text)
			# The sign-off (R3-02): its ways out are its key row - R (SELECT on
			# a pad) for a new game - and it takes no ENTER once its words are out.
			var named: bool = main.dialogue != null and String(main.dialogue.ceremony_keys).contains("new game")
			var holding: bool = main.dialogue != null and main.dialogue.visible and main._dialogue_queue.is_empty() \
				and bool(main._sign_off_up) and named
			if not holding:
				_walkout += 1
				if _walkout > 60:
					_check(false, "the closing card holds the screen")
					_stage = 9
					return false
				if main.dialogue != null and main.dialogue.visible:
					_tap_code(KEY_ENTER)
				elif not main._dialogue_queue.is_empty():
					main._on_dialogue_dismissed()
				_wait = SETTLE - 6
				return false
			_check(true, "the closing card holds the screen")
			_check(body.contains("held") or named, "the closing card names the way back")
			_shot("closing_card")
		9:
			if main.saves != null:
				main.saves.clear_saves()
			if main.progress != null and main.progress.has_method("clear"):
				main.progress.clear()
			if _failures.is_empty():
				print("RUN_CERT PASSED: full run to the good ending, %d shots%s" % [
					_shot_index, " (on a gamepad)" if _pad else "",
				])
			else:
				for failure in _failures:
					print("RUN_CERT FAIL " + failure)
				print("RUN_CERT FAILED: %d problems" % _failures.size())
			return true
	_stage += 1
	return false


func _check(ok: bool, what: String) -> void:
	print("RUN_CERT %s %s" % ["ok " if ok else "MISS", what])
	if not ok:
		_failures.append(what)


func _shot(name: String) -> void:
	# Headless runs certify the flow without opening a window; shots are a
	# bonus of windowed runs only.
	var texture := root.get_texture()
	if texture == null:
		return
	var image := texture.get_image()
	if image == null:
		return
	_shot_index += 1
	image.save_png("%s/%02d_%s.png" % [OUT, _shot_index, name])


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


func _hypothesis(canonical: bool) -> String:
	var fallback := ""
	for entry in main.content.get("reports", []):
		var report: Dictionary = entry
		if bool(report.get("is_canonical", false)) == canonical:
			return String(report.get("id", ""))
		fallback = String(report.get("id", ""))
	return fallback


func _tap_code(key: Key) -> void:
	if _pad and PAD_FOR_KEY.has(key):
		_tap_pad(PAD_FOR_KEY[key])
		return
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)


func _tap_physical(key: Key) -> void:
	if _pad and PAD_FOR_KEY.has(key):
		_tap_pad(PAD_FOR_KEY[key])
		return
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)


func _tap_pad(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
