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
##       add `-- --reload` to save and reload mid-shift, then play the rest on that save.
##       add `-- --opening` to pin the opening trial on (batch 77): the run
##       must see the opening scene before the first room and ends it on ENTER.
##       add `-- --demo` to play the web demo (shift one only): the run stops
##       on the demo's end card, shot as is and again after a blocked tab
##       (its "note it down" line). Not a full-run certificate.
##       add `-- --full` to play the "Windows Full" build that is sold (T22:
##       sell_build and opening_trial pinned on): the same full run to the
##       good ending, and no code, form key, form link or follow line may be
##       on screen at any point of it.
##       add `-- --board-v2` to pin the T30 board prototype on (board_play_v2):
##       the same run to the good ending, and in each shift CONNECTIONS is
##       played by key - one wrong link, then the shift's check of true ones
##       (2 in shift one, 3 after: link_check) - and must stamp and lock them,
##       with no slot priced OK-green on the way.
## Out:  build/run_cert/*.png (build/run_cert/<code>/ in a language) and
##       RUN_CERT lines; RUN_CERT PASSED at end.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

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
## `--demo`: the web demo pinned on; the run ends on its end card.
var _demo := false
## `--full`: the sold build pinned on. Frames watched for beta words, frames
## that showed any, and what the first one showed.
var _full := false
## `--board-v2`: the T30 board prototype, and the shift whose links are drawn.
var _board_v2 := false
var _links_chapter := -1
var _stamps_seen := 0
var _sell_frames := 0
var _sell_bad := 0
var _sell_first_bad := ""
var _sell_re: RegEx = null
var _sell_words: Array[String] = []
var _full_from := ""
var _full_end_shot := false
## When the run began (ms ticks), so the demo's play minutes can be bounded.
var _started_msec := 0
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
## `--reload`: save mid-shift, boot a fresh game from that save, prove it
## came back, then file on the fresh game. `_reloads` is how many finished.
var _reload: bool = false
## `--opening`: the opening trial pinned on; seen once before the first room.
var _opening: bool = false
var _saw_opening: bool = false
var _opening_checked: bool = false
## Read off the scene itself: it was on screen with a line showing, and its
## own `finished` said a skip ended it (a scene that ran out says false).
var _opening_drawn: bool = false
var _opening_skipped: bool = false
var _reloads: int = 0
var _save_root: String = "user://saves_run_cert"
var _reload_before: Dictionary = {}
var _live_chapter: int = 0
var _live_actions: int = 0
var _live_flags: Array[String] = []
var _live_evidence: Array[String] = []
var _live_player: Vector2 = Vector2.ZERO
var _live_had_player: bool = false
var _reload_ticks: int = 0
var _reload_drain: int = 0
var _reload_card_wait: int = 0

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
	_reload = OS.get_cmdline_user_args().has("--reload")
	_opening = OS.get_cmdline_user_args().has("--opening")
	_demo = OS.get_cmdline_user_args().has("--demo")
	_started_msec = Time.get_ticks_msec()
	if _demo:
		SettingsService.demo_forced = 1
		_out = OUT + "_demo"
	_full = OS.get_cmdline_user_args().has("--full")
	if _full:
		# The preset's two features: the store rule and the opening scene.
		SettingsService.sell_forced = 1
		_opening = true
		_out = OUT + "_full"
	if _opening:
		SettingsService.opening_forced = 1
	_board_v2 = OS.get_cmdline_user_args().has("--board-v2")
	if _board_v2:
		SettingsService.board_v2_forced = 1
		_out = OUT + "_board_v2"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
	if not _lang.is_empty():
		_out = "%s/%s" % [_out, _lang]
		_save_root = "user://saves_run_cert_%s" % _lang
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	main.configure_for_test(_save_root)
	if not _lang.is_empty():
		# Its own settings file, saved before boot, which reads it.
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
	_watch_sell()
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
			if _opening and main.opening_up():
				# The key a player has: ENTER ends the opening scene.
				if not _saw_opening:
					var scene = main.opening
					_opening_drawn = scene.visible and scene.highest_line() >= 0
					scene.finished.connect(func() -> void: _opening_skipped = scene.ended_by_skip(), CONNECT_ONE_SHOT)
				_saw_opening = true
				_tap_code(KEY_ENTER)
				_wait = SETTLE - 6
				return false
			if _opening and not _opening_checked:
				_opening_checked = true
				_check(_saw_opening, "the opening scene plays before the first room")
				_check(_opening_drawn, "the opening scene is on screen with a line showing")
				_check(_opening_skipped and not main.opening_up(), "ENTER ends the opening scene")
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
			if _reload:
				_stage = 18
				return false
			_tap_physical(KEY_B)
		5:
			_check(main.board_ui != null and main.board_ui.visible, "chapter %d board opens to file" % (_chapter + 1))
			if _board_v2 and _links_chapter != _chapter:
				# T30: CONNECTIONS first, played by key; then on to FILE.
				_links_chapter = _chapter
				_draw_links_by_key()
				_stage = 60
				return false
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
			# The filing press waits ARM_SETTLE_MS after the arming one (a
			# mash filed; sweep 11/11). The stages are paced in frames and a
			# parked window may run them faster than 60 a second, so the wait
			# is taken on the clock the report reads.
			OS.delay_msec(int(main.report_ui.ARM_SETTLE_MS) + 40)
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
			if _demo:
				_stage = 30
				_walkout = 0
				return false
			if _full and not main.next_chapter_path().is_empty():
				# `--full`: the shift's closing card is played the way a
				# player meets it (stage 40), since it is the card that
				# carried shift one's code and the form key.
				_stage = 40
				_walkout = 0
				_full_from = String(main.chapter_path)
				_full_end_shot = false
				return false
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
			if is_instance_valid(main) and main.saves != null:
				main.saves.clear_saves()
			if is_instance_valid(main) and main.progress != null and main.progress.has_method("clear"):
				main.progress.clear()
			_report_glyphs()
			_report_sell()
			if _failures.is_empty():
				var passed_tail: String = " (on a gamepad)" if _pad else ""
				if _board_v2:
					passed_tail += " (board v2: links drawn by key, stamp and locks in %d shifts)" % _stamps_seen
				if _reload:
					passed_tail += " with %d reloads" % _reloads
				if _full:
					passed_tail += " (Windows Full: no code or form on %d frames)" % _sell_frames
				if _demo:
					print("RUN_CERT DEMO PASSED: shift one to the demo end card, %d shots%s" % [_shot_index, passed_tail])
					return true
				print("RUN_CERT PASSED: full run to the good ending, %d shots%s" % [
					_shot_index, passed_tail,
				])
			else:
				for failure in _failures:
					print("RUN_CERT FAIL " + failure)
				print("RUN_CERT FAILED: %d problems" % _failures.size())
				# A failed run leaves with exit code 1 (batch 85): the gate
				# used to see 0 and had only the printed line to go by.
				quit(1)
			return true
		60:
			# `--board-v2`: the links the keys drew stand - the wrong one
			# too - and the three true ones stamp, naming none.
			var relations: Array = (main.board.snapshot() as Dictionary).get("relations", [])
			var canvas = main.board_ui.get_node("BoardCanvas")
			var size := int(main.board.link_threshold())
			_check(relations.size() == size + 1, "chapter %d %d links drawn by key, one wrong (got %d)" % [_chapter + 1, size + 1, relations.size()])
			_check(int(main.board.true_link_count()) == size, "chapter %d %d of them true" % [_chapter + 1, size])
			_check((main.board.locked_keys() as Array).size() == size, "chapter %d the true ones lock" % (_chapter + 1))
			var stamp := String(canvas.link_stamp_text())
			var words := tr(String(canvas.STAMP_WORDS.get(size, canvas.LINK_STAMP)))
			_check(stamp == words, "chapter %d CONNECTIONS stamps %s (got '%s')" % [_chapter + 1, words, stamp])
			if stamp == words:
				_stamps_seen += 1
			var logged: Array = main.progress.board_log()
			_check(logged.size() >= size * 2 + 1, "chapter %d draws and locks are in the local log (%d entries)" % [_chapter + 1, logged.size()])
			for slot_id in main.board_ui.slot_order:
				_check(canvas._price_color(String(slot_id)) != UiPalette.OK,
					"chapter %d %s's tab is not OK-green with the case built" % [_chapter + 1, slot_id])
				_check(String(canvas._tab_price(String(slot_id))) == tr(canvas.PINNED_COUNT) % (canvas._placed_in(String(slot_id)) as Array).size(),
					"chapter %d %s's tab shows its pins" % [_chapter + 1, slot_id])
			_check(canvas.file_frame_color() != UiPalette.OK, "chapter %d the FILE plate is not OK-green" % (_chapter + 1))
			_shot("ch%d_links" % (_chapter + 1))
			_stage = 5
			return false
		40:
			# `--full`: payoff card, then the shift's closing card, by key,
			# until the next shift has begun.
			if String(main.chapter_path) != _full_from:
				_check(_full_end_shot, "Windows Full: shift %d's closing card was on screen" % (_chapter + 1))
				_chapter += 1
				_stage = 16
				_wait = SETTLE - 30
				return false
			_walkout += 1
			if _walkout > 80:
				_check(false, "Windows Full: shift %d's closing card leads to the next shift" % (_chapter + 1))
				_stage = 15
				return false
			if main.dialogue != null and main.dialogue.visible:
				if bool(main._chapter_end_shown) and not _full_end_shot:
					_full_end_shot = true
					_shot("ch%d_shift_end" % (_chapter + 1))
				_tap_code(KEY_ENTER)
			else:
				main._on_dialogue_dismissed()
			_wait = SETTLE - 6
			return false
		30:
			# `--demo`: on to the demo's end card, its words all out. Stages
			# 30-31 are the demo's own: 18-26 belong to `--reload`, and match
			# runs the first arm that fits.
			var up: bool = bool(main._demo_end_up) and main.dialogue != null and main.dialogue.visible \
				and main.dialogue.ceremony_keys_shown()
			if not up:
				_walkout += 1
				if _walkout > 60:
					_check(false, "the demo end card comes up after the filing")
					_stage = 15
					return false
				if main.dialogue != null and main.dialogue.visible and not bool(main._demo_end_up):
					_tap_code(KEY_ENTER)
				elif main.dialogue == null or not main.dialogue.visible:
					main._on_dialogue_dismissed()
				_wait = SETTLE - 6
				return false
			_check(true, "the demo end card comes up after the filing")
			_check(not String(main.progress.shift_one_code()).is_empty(), "the demo's code is kept")
			# T25b: real frames, through DisplayKeys._process and the tick
			# clock, timed shift one; frozen at the code as whole minutes,
			# never more than the wall time this run has taken.
			var wall_minutes: int = int(ceil(float(Time.get_ticks_msec() - _started_msec) / 60000.0))
			var minutes: int = int(main.progress.shift_one_minutes()) if main.progress.has_method("shift_one_minutes") else -1
			_check(minutes >= 1 and minutes <= wall_minutes,
				"the real play clock timed shift one (%d min, run %d min)" % [minutes, wall_minutes])
			_shot("demo_end_card")
			# A tab the browser refuses: the stand-in opener says no.
			main.form_opener = func(_url: String) -> bool: return false
			_tap_code(KEY_O)
			_stage = 31
			return false
		31:
			var body := "" if main.dialogue == null else String(main.dialogue.body_label.text)
			_check(body.contains(tr(main.COMPLETION_CODE_HINT)), "a blocked tab puts the 'note it down' line on the card")
			_shot("demo_end_card_blocked")
			_stage = 15
			return false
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
		# `--reload` only (stage 4 jumps here). New numbers, one step a tick.
		18:
			_reload_drain = 0
			_reload_ticks = 0
			_reload_card_wait = 0
			_reload_before = {}
			if is_instance_valid(main):
				var before: Dictionary = main.make_snapshot()
				_reload_before = before
				var saved: Dictionary = {"ok": false}
				if main.saves != null:
					saved = main.saves.save_stable(before)
				_check(bool(saved.get("ok", false)), "chapter %d saves before the reload" % (_chapter + 1))
			else:
				_check(false, "chapter %d saves before the reload" % (_chapter + 1))
		19:
			_remember_live()
		20:
			_drop_main()
		21:
			_boot_fresh_main()
		22:
			# SETTLE frames already ran since the fresh game was added. Then
			# up to 120 ticks for the title. No title: fail and print (stage 15).
			_reload_ticks += 1
			var title_up: bool = is_instance_valid(main) and main.title_screen != null and main.title_screen.visible
			if not title_up and _reload_ticks < 120:
				_wait = SETTLE - 1
				return false
			_check(title_up, "chapter %d reload: the title offers to continue" % (_chapter + 1))
			var banner_clear: bool = is_instance_valid(main) and (main.recovery_notice == null or not main.recovery_notice.visible)
			_check(banner_clear, "chapter %d reload: no recovery banner" % (_chapter + 1))
			if not title_up:
				_stage = 15
				return false
			main._dismiss_title()
		23:
			if not is_instance_valid(main):
				_check(false, "chapter %d reload: briefing drains" % (_chapter + 1))
				_stage = 15
				return false
			var dialogue_up: bool = main.dialogue != null and main.dialogue.visible
			var queued: bool = not main._dialogue_queue.is_empty()
			if dialogue_up or queued:
				_reload_drain += 1
				if _reload_drain > 60:
					_check(false, "chapter %d reload: briefing drains" % (_chapter + 1))
				else:
					if dialogue_up:
						_tap_code(KEY_ENTER)
					else:
						main._on_dialogue_dismissed()
					_wait = SETTLE - 6
					return false
		24:
			_compare_reload_snapshot()
		25:
			_compare_live()
		26:
			# Continue puts the chapter card up, and that card blocks B.
			# Wait it out (same bound as stage 17) so the fresh game can file.
			if is_instance_valid(main) and _chapter_card(true) != null and _reload_card_wait < 600:
				_reload_card_wait += 1
				_wait = SETTLE - 6
				return false
			if not is_instance_valid(main):
				_check(false, "chapter %d reload: the room is back" % (_chapter + 1))
				_stage = 15
				return false
			_shot("ch%d_reloaded" % (_chapter + 1))
			_tap_physical(KEY_B)
			_reloads += 1
			_stage = 5
			return false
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


## `--full`: every frame, the words on screen and the form/code state behind
## the cards and the pause menu. Nothing may name a code, the form, the form
## key or the follow line.
func _watch_sell() -> void:
	if not _full or not is_instance_valid(main):
		return
	if _sell_re == null:
		_sell_re = RegEx.create_from_string("(FRG|FS1|FP1)-[0-9A-Z]{4}-[0-9A-Z]{4}")
		var consts: Dictionary = main.get_script().get_script_constant_map()
		for key in ["FORM_KEY", "FORM_BLOCKED", "FORM_SEND_LINE", "COMPLETION_CODE_HINT", "SHIFT_ONE_CODE_HINT", "FOLLOW_LINE", "DEMO_END_LINE"]:
			var words := tr(String(consts.get(key, "")))
			if not words.is_empty():
				_sell_words.append(words)
		_sell_words.append_array(["itch.io", "docs.google"])
	_sell_frames += 1
	var seen: Array[String] = []
	_texts_on_screen(root, seen)
	if main.dialogue != null:
		seen.append("form_pair=" + String(main.dialogue.form_pair))
	seen.append("card_form_code=" + String(main._card_form_code))
	seen.append("progress_code=" + String(main.progress_code()))
	seen.append("stored_code=" + String(main.stored_completion_code()))
	if main.pause_menu != null:
		seen.append("pause_form=" + String(main.pause_menu.form_pair_text()))
	for text in seen:
		var bad := _sell_re.search(text) != null
		if not bad:
			for words in _sell_words:
				if text.contains(words):
					bad = true
					break
		if not bad and text.begins_with("form_pair=") and text != "form_pair=":
			bad = true
		if bad:
			_sell_bad += 1
			if _sell_first_bad.is_empty():
				_sell_first_bad = "stage %d, chapter %d: %s" % [_stage, _chapter + 1, text.left(160).replace("\n", " / ")]
			return


func _texts_on_screen(node: Node, out: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is Label:
		out.append(String((node as Label).text))
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).get_parsed_text())
	elif node is Button:
		out.append(String((node as Button).text))
	for child in node.get_children():
		_texts_on_screen(child, out)


func _report_sell() -> void:
	if not _full:
		return
	_check(_sell_frames > 0, "Windows Full: the run was watched for beta words (%d frames)" % _sell_frames)
	_check(_sell_bad == 0, "Windows Full: no code, form or follow line on any frame (%d bad; first: %s)" % [_sell_bad, _sell_first_bad])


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


## `--board-v2`: to CONNECTIONS by RIGHT, then each link as a player draws
## it - DOWN to the first piece, ENTER, DOWN to the verb, ENTER, DOWN to the
## second piece, ENTER (the picker goes back to its top after each ENTER).
## One wrong link, then the first true ones whose ends are gathered, as
## many as the shift checks at once (its board's link_check).
func _draw_links_by_key() -> void:
	var board_ui = main.board_ui
	var tabs: int = board_ui.focus_order.size()
	for _step in posmod(board_ui.focus_order.find("relations") - int(board_ui.focus_index), tabs):
		_tap_code(KEY_RIGHT)
	var nodes: Array = board_ui._available_nodes()
	var verbs: Array = board_ui.link_verbs()
	var keys: Dictionary = {}
	var links: Array = []
	for relation in main.content.get("board", {}).get("allowed_relations", []):
		var r: Dictionary = relation
		keys["%s|%s|%s" % [r["from"], r["relation"], r["to"]]] = true
	var size := int(main.board.link_threshold())
	for relation in main.content.get("board", {}).get("allowed_relations", []):
		var r: Dictionary = relation
		if links.size() >= size:
			break
		if nodes.has(r["from"]) and nodes.has(r["to"]):
			links.append([String(r["from"]), String(r["relation"]), String(r["to"])])
	if not links.is_empty():
		var from_id := String(links[0][0])
		var wrong: Array = []
		for verb in verbs:
			for to_id in nodes:
				if wrong.is_empty() and to_id != from_id and not keys.has("%s|%s|%s" % [from_id, verb, to_id]):
					wrong = [from_id, String(verb), String(to_id)]
		if not wrong.is_empty():
			links.push_front(wrong)
	for link in links:
		var to_list := nodes.duplicate()
		to_list.erase(link[0])
		for pick in [nodes.find(link[0]), verbs.find(link[1]), to_list.find(link[2])]:
			for _step in maxi(0, int(pick)):
				_tap_code(KEY_DOWN)
			_tap_code(KEY_ENTER)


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


func _remember_live() -> void:
	_live_chapter = _chapter
	_live_actions = 0
	_live_flags.clear()
	_live_evidence.clear()
	_live_had_player = false
	_live_player = Vector2.ZERO
	if not is_instance_valid(main):
		return
	if main.chapter != null:
		_live_actions = int(main.chapter.action_count)
		_live_flags = _flag_keys()
	if main.evidence != null:
		_live_evidence = _evidence_ids()
	if main.player is Node2D:
		_live_had_player = true
		_live_player = (main.player as Node2D).position


func _flag_keys() -> Array[String]:
	var keys: Array[String] = []
	if not is_instance_valid(main) or main.chapter == null:
		return keys
	for flag_key in main.chapter.flags.keys():
		keys.append(String(flag_key))
	keys.sort()
	return keys


func _evidence_ids() -> Array[String]:
	var ids: Array[String] = []
	if not is_instance_valid(main) or main.evidence == null:
		return ids
	for clue_id in main.evidence.collected_ids():
		ids.append(String(clue_id))
	ids.sort()
	return ids


func _drop_main() -> void:
	if is_instance_valid(main):
		var parent: Node = main.get_parent()
		if parent != null:
			parent.remove_child(main)
		main.free()
	main = null


func _boot_fresh_main() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		main = null
		return
	main = packed.instantiate()
	main.configure_for_test(_save_root)
	root.add_child(main)
	if main.content.is_empty():
		main.boot()
	_reload_ticks = 0


func _compare_reload_snapshot() -> void:
	var after: Dictionary = {}
	if is_instance_valid(main):
		after = main.make_snapshot()
	var names: Array[String] = []
	for key in _reload_before.keys():
		var name: String = String(key)
		if not names.has(name):
			names.append(name)
	for key in after.keys():
		var name: String = String(key)
		if not names.has(name):
			names.append(name)
	names.sort()
	var mismatched: bool = false
	var chapter_no: int = _chapter + 1
	for name in names:
		var in_before: bool = _reload_before.has(name)
		var in_after: bool = after.has(name)
		var same: bool = in_before and in_after and JSON.stringify(_reload_before[name], "", true) == JSON.stringify(after[name], "", true)
		if not same:
			mismatched = true
			_check(false, "chapter %d reload: field '%s' comes back as saved" % [chapter_no, name])
	if not mismatched:
		_check(true, "chapter %d reload: field 'all' comes back as saved" % chapter_no)


func _compare_live() -> void:
	var chapter_no: int = _chapter + 1
	var fresh_chapter: int = -1
	if is_instance_valid(main):
		fresh_chapter = int(main.chapter_paths.find(main.chapter_path))
	_check(fresh_chapter == _live_chapter, "chapter %d reload: chapter index comes back" % chapter_no)
	var actions: int = -1
	if is_instance_valid(main) and main.chapter != null:
		actions = int(main.chapter.action_count)
	_check(actions == _live_actions, "chapter %d reload: action count comes back" % chapter_no)
	_check(_flag_keys() == _live_flags, "chapter %d reload: flag keys comes back" % chapter_no)
	_check(_evidence_ids() == _live_evidence, "chapter %d reload: collected ids comes back" % chapter_no)
	if _live_had_player:
		var pos_ok: bool = false
		if is_instance_valid(main) and main.player is Node2D:
			var at: Vector2 = (main.player as Node2D).position
			pos_ok = absf(at.x - _live_player.x) <= 1.0 and absf(at.y - _live_player.y) <= 1.0
		_check(pos_ok, "chapter %d reload: player position comes back" % chapter_no)
