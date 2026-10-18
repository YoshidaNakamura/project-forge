extends SceneTree

## The pre-publish certification: one full run, rendered.
##
## Headless tests prove the rules; the capture tool proves single screens.
## This probe plays an entire run - all three shifts to the good ending -
## in a real window, so every draw layer (board columns, filing cards,
## ceremony, toasts, fades) renders across every chapter's real states.
## Each shift is filed through the report itself, by key (R3-01): FILE on
## the board, a pick, ENTER to arm, ENTER to file. It fails loudly if any
## milestone does not appear, and saves a shot of each so the run can be
## reviewed like a filmstrip.
##
## Run:  godot --path . --script res://tools/playtest_run.gd
##       add `-- --pad` to play the same run on a gamepad: every key the
##       run presses is sent as the pad button that stands for it; add
##       `-- --lang=vi` (any offered code) to play it in that language.
## Out:  build/run_cert/*.png (build/run_cert/<code>/ in a language) and
##       RUN_CERT lines; RUN_CERT PASSED at end.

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
## The language the run is played in ("" = English) and where its shots go.
var _lang := ""
var _out := OUT
## Ticks spent waiting for the report's FILED stamp to go, frames the stamp
## has been seen standing (shot on its second, once drawn), and whether the
## payoff card has had its settle after it.
var _linger := 0
var _stamp_frames := 0
var _filed_settled := false
## The keys on screen name the device the run plays on, on every frame (R4:
## a pad left plugged in with a drifting stick flipped the keyboard run's
## hints to "B back" mid-run). On a pad, from the first press it is heard.
## Frames watched, frames in the wrong words, and where the first was.
var _glyph_frames := 0
var _glyph_wrong := 0
var _glyph_first_wrong := ""
var _pad_heard := false
## Any pad plugged in while the run plays: the largest deflection each of
## its axes reached ("device:axis" -> |value|), so the log says what drift
## the run was played through.
var _axis_peak := {}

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
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
	if not _lang.is_empty():
		_out = "%s/%s" % [OUT, _lang]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	if _lang.is_empty():
		main.configure_for_test("user://saves_run_cert")
	else:
		# Its own settings file, saved before boot, which reads it.
		main.configure_for_test("user://saves_run_cert_%s" % _lang)
		main.settings.set_language(_lang)
		main.settings.save_settings()
		if main.settings.language() != _lang:
			_failures.append("--lang=%s is not a language the game knows" % _lang)
	main.saves.clear_saves()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.add_child(main)
	if main.content.is_empty():
		main.boot()


## Frame-driven so tweens, typewriters, particles and fades really run
## between milestones. Each stage settles, checks, shoots, moves on.
func _process(_delta: float) -> bool:
	_watch_glyphs()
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
			# The case built to every slot's minimum, then filed the way a
			# player files it (R3-01): B, FILE, ENTER, a pick, ENTER, ENTER.
			_fill_board()
			_tap_physical(KEY_B)
		5:
			_check(main.board_ui != null and main.board_ui.visible, "chapter %d board opens to file" % (_chapter + 1))
			# RIGHT to the FILE tab from whichever tab the board kept (it
			# remembers its focus across ESC), then ENTER.
			var tabs: int = main.board_ui.focus_order.size()
			for _step in posmod(main.board_ui.focus_order.find("report") - int(main.board_ui.focus_index), tabs):
				_tap_code(KEY_RIGHT)
		6:
			var on_file: bool = main.board_ui.focus_order[int(main.board_ui.focus_index)] == "report"
			_check(on_file, "chapter %d RIGHT reaches the FILE tab" % (_chapter + 1))
			_shot("ch%d_file_pane" % (_chapter + 1))
			_tap_code(KEY_ENTER)
		7:
			_check(main.report_ui != null and main.report_ui.visible, "chapter %d ENTER on FILE opens the report" % (_chapter + 1))
			_check(main.board_ui == null or not main.board_ui.visible, "chapter %d board goes down under the report" % (_chapter + 1))
			_check(int(main.report_ui.selected_index) < 0, "chapter %d report opens with nothing chosen" % (_chapter + 1))
			var ids: Array = main.report_ui.hypothesis_ids()
			for _step in ids.find(_hypothesis(true)) + 1:
				_tap_code(KEY_DOWN)
		8:
			# The report takes no key in its first moments (report_panel.OPEN_GUARD_MS).
			if Time.get_ticks_msec() - int(main.report_ui.get("_opened_msec")) < int(main.report_ui.OPEN_GUARD_MS) + 50:
				_wait = SETTLE - 6
				return false
			_check(String(main.report_ui._selected_id()) == _hypothesis(true), "chapter %d DOWN reaches the canonical conclusion" % (_chapter + 1))
			_check(bool(main.report_ui.can_file()), "chapter %d the built case is ready to file" % (_chapter + 1))
			_shot("ch%d_report" % (_chapter + 1))
			_tap_code(KEY_ENTER)
		9:
			_check(bool(main.report_ui.armed()), "chapter %d the first ENTER arms the filing" % (_chapter + 1))
			_tap_code(KEY_ENTER)
			# The stamp stands FILED_HOLD_S (0.45 s): back in two frames, then
			# every frame, so it is caught standing and shot before it goes.
			_wait = SETTLE - 2
		10:
			# The report stamps the chosen card FILED and holds it a moment
			# before it goes (R3-08): shoot the stamp while it stands - on its
			# second frame up, once the canvas has drawn it - then wait the
			# report down, then a settle, so the payoff card is up and typing
			# when it is shot. Polled every frame, not counted: a parked
			# window's rate is not the clock's.
			if main.report_ui != null and main.report_ui.visible and _linger < 600:
				if main.report_ui.has_method("filed") and bool(main.report_ui.filed()):
					_stamp_frames += 1
					if _stamp_frames == 2:
						_shot("ch%d_stamp" % (_chapter + 1))
				_linger += 1
				_wait = SETTLE - 1
				return false
			if not _filed_settled:
				_filed_settled = true
				return false
			_check(_stamp_frames >= 2, "chapter %d the chosen card wore its FILED stamp (seen %d frames)" % [_chapter + 1, _stamp_frames])
			_linger = 0
			_stamp_frames = 0
			_filed_settled = false
			_check(main.chapter.flags.has("report_submitted"), "chapter %d the second ENTER files it" % (_chapter + 1))
			_check(main.report_ui == null or not main.report_ui.visible, "chapter %d report goes down once filed" % (_chapter + 1))
			var title := "" if main.dialogue == null or main.dialogue.speaker_label == null else String(main.dialogue.speaker_label.text)
			# The payoff card wears the chapter's conclusion title, in the
			# language the run plays in (REPORT FILED - ... in English).
			var filed_title := String((main.content.get("conclusion_copy", {}) as Dictionary).get("title", ""))
			_check(not title.is_empty() and title == filed_title and (not _lang.is_empty() or title.begins_with("REPORT FILED")),
				"chapter %d payoff card is titled with its conclusion title (got '%s')" % [_chapter + 1, title])
			_shot("ch%d_filed" % (_chapter + 1))
			if main.advance_to_next_chapter():
				_chapter += 1
				# The bookends (R3-08): the chapter card with its words in, then
				# the briefing under it with the save receipt, once it lifts.
				_stage = 16
				_wait = SETTLE - 30
				return false
			# Last shift: the walk-out happens in stage 11, one dismissal per
			# tick, because the closing cards present themselves deferred.
		11:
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
					_stage = 15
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
		12:
			_check(not main._ending.is_empty(), "committing resolves an ending")
			_check(bool(main._ending.get("is_good", false)), "the resolved ending is the good one")
			_check(main.dialogue != null and main.dialogue.visible, "the ending starts playing")
			_shot("ending_ceremony")
			_tap_code(KEY_ENTER)
		13:
			_tap_code(KEY_ENTER)
		14:
			var body := "" if main.dialogue == null or main.dialogue.body_label == null else String(main.dialogue.body_label.text)
			# The sign-off (R3-02): its ways out are its key row - R (SELECT on
			# a pad) for a new game - and it takes no ENTER once its words are out.
			var named: bool = main.dialogue != null and String(main.dialogue.ceremony_keys).contains(tr(main.NEW_GAME_KEYS).trim_prefix("R "))
			var holding: bool = main.dialogue != null and main.dialogue.visible and main._dialogue_queue.is_empty() \
				and bool(main._sign_off_up) and named
			if not holding:
				_walkout += 1
				if _walkout > 60:
					_check(false, "the closing card holds the screen")
					_stage = 15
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
		15:
			if main.saves != null:
				main.saves.clear_saves()
			if main.progress != null and main.progress.has_method("clear"):
				main.progress.clear()
			_report_glyphs()
			if _failures.is_empty():
				print("RUN_CERT PASSED: full run to the good ending, %d shots%s" % [
					_shot_index, " (on a gamepad)" if _pad else "",
				])
			else:
				for failure in _failures:
					print("RUN_CERT FAIL " + failure)
				print("RUN_CERT FAILED: %d problems" % _failures.size())
			return true
		16:
			# Half a second into the next shift: the title card, its words in.
			_check(_chapter_card() != null, "chapter %d opens on its title card" % (_chapter + 1))
			_shot("ch%d_card" % (_chapter + 1))
			_wait = SETTLE - 6
		17:
			# The card holds, lifts on its own and dithers away, and the save
			# receipt comes up as it lifts. Polled until the card is gone, not
			# counted: the harness counts frames, and a parked window's rate
			# is not the clock's - a counted wait overshot the 2-s receipt.
			if _chapter_card(true) != null and _linger < 600:
				_linger += 1
				_wait = SETTLE - 6
				return false
			_linger = 0
			_check(_chapter_card(true) == null, "chapter %d card lifts on its own" % (_chapter + 1))
			_check(main.dialogue != null and main.dialogue.visible, "chapter %d briefing stands under the lifted card" % (_chapter + 1))
			_check(_toast_up(tr("PROGRESS SAVED")), "chapter %d save receipt shows once the card has lifted" % (_chapter + 1))
			_shot("ch%d_briefing" % (_chapter + 1))
			_stage = 0  # on to stage 1: the briefing drains
	_stage += 1
	return false


## The chapter card over the room, if one is up: chapter_card.gd, a child
## of Main while it shows, the one layer there with a `lifted` signal. A
## card on its way out (lifted, dithering away) counts only with
## `leaving_too`.
func _chapter_card(leaving_too := false) -> Node:
	for child in main.get_children():
		if child is CanvasLayer and child.has_signal("lifted") \
				and (leaving_too or not bool(child.get("_leaving"))):
			return child
	return null


## A toast with these words (hud.show_toast), visible.
func _toast_up(text: String) -> bool:
	if main.hud == null:
		return false
	for child in main.hud.get_children():
		var label := child as Label
		if label != null and label.text == text and label.modulate.a > 0.5:
			return true
	return false


## Every frame: which words the keys on screen are drawn in, against the
## device the run plays on; and the sticks of any pad plugged in.
func _watch_glyphs() -> void:
	for device in Input.get_connected_joypads():
		for axis in JOY_AXIS_SDL_MAX:
			var key := "%d:%d" % [device, axis]
			var value := absf(Input.get_joy_axis(device, axis as JoyAxis))
			if value > float(_axis_peak.get(key, 0.0)):
				_axis_peak[key] = snappedf(value, 0.001)
	if _pad:
		_pad_heard = _pad_heard or InputGlyphs.pad
		if not _pad_heard:
			return
	_glyph_frames += 1
	if InputGlyphs.pad != _pad:
		_glyph_wrong += 1
		if _glyph_first_wrong.is_empty():
			_glyph_first_wrong = " - first at stage %d, chapter %d" % [_stage, _chapter + 1]


func _report_glyphs() -> void:
	var pads: Array[String] = []
	for device in Input.get_connected_joypads():
		pads.append("%d '%s'" % [device, Input.get_joy_name(device)])
	print("RUN_CERT note pads plugged in: %s; axis peaks %s" % [
		", ".join(pads) if not pads.is_empty() else "none", str(_axis_peak),
	])
	if _pad:
		_check(_pad_heard, "the pad's first press woke the pad's words")
	_check(_glyph_wrong == 0, "the keys on screen named the %s on every frame (%d of %d wrong%s)" % [
		"pad" if _pad else "keyboard", _glyph_wrong, _glyph_frames, _glyph_first_wrong,
	])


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
	image.save_png("%s/%02d_%s.png" % [_out, _shot_index, name])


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


## The case built to every slot's minimum from what the shift gathered; the
## board's own rule (place_node) decides what goes where, and each clue goes
## only to a slot it names. The keys then file
## it through the report, so the panel is played, not bypassed.
func _fill_board() -> void:
	for slot in main.content.get("board", {}).get("slots", []):
		var slot_id := String((slot as Dictionary).get("id", ""))
		var accepts: Array = (slot as Dictionary).get("accepts", [])
		var minimum := int((slot as Dictionary).get("minimum", 0))
		var counted := 0
		for node in main.content.get("board", {}).get("nodes", []):
			if counted >= minimum:
				break
			var node_def: Dictionary = node
			var evidence_id := String(node_def.get("evidence_id", ""))
			if not accepts.has(String(node_def.get("type", ""))) or evidence_id.is_empty():
				continue
			# A card counts only in a slot its clue names (R4 P7).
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
