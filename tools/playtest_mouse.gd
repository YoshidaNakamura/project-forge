extends SceneTree

## The mouse certification: real clicks through the OS input path.
##
## Headless tests call each panel's handlers directly; playtest_run certifies
## a full keyboard run. This probe sends InputEventMouseButton and motion
## through Input.parse_input_event at window coordinates, so a Control that
## eats the click, Main stealing it, or a wrong coordinate transform fails
## loudly. Keys reach screens only where clicks cannot (briefing, B for the
## board); every assertion is a click.
##
## Run:  godot --path . --script res://tools/playtest_mouse.gd
##       add `-- --opening` to pin the opening trial on (batch 77): the
##       opening scene must show, and a left click on the room must end it.
## Out:  MOUSE_CERT lines; MOUSE_CERT PASSED at end.

const InteractionResult := preload("res://scripts/core/interaction_result.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

const SETTLE := 24

var main
var _failures: Array[String] = []
var _stage := 0
var _wait := 0
var _linger := 0
## Pin-test scratch: first slot, its second list entry, and where to click it.
var _pin_slot := ""
var _pin_node := ""
var _pin_row := Vector2(-1, -1)
var _pin_n := 0
var _first_open_card := 0
var _file_ready := false
## The first screens' clicks (picker, settings, credits) are checked once.
var _front_checked := false
## The COMMIT chip check: 0 not yet, 1 plate open and waiting, 2 done.
var _chip_state := 0
var _chip_actions_before := 0
var _chip_ticks := 0
const CHIP_TICKS_MAX := 120
## `--opening`: the opening trial pinned on; checked once before the room.
var _opening := false
var _opening_clicked := false
var _opening_checked := false
## The scene's own `finished` said a skip ended it (false if it ran out).
var _opening_skipped := false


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
	_opening = OS.get_cmdline_user_args().has("--opening")
	if _opening:
		SettingsService.opening_forced = 1
	var packed: PackedScene = load("res://scenes/main.tscn")
	main = packed.instantiate()
	main.configure_for_test("user://saves_mouse_cert")
	main.saves.clear_saves()
	if main.progress != null and main.progress.has_method("clear"):
		main.progress.clear()
	root.add_child(main)
	if main.content.is_empty():
		main.boot()


func _process(_delta: float) -> bool:
	_wait += 1
	if _wait < SETTLE:
		return false
	_wait = 0
	match _stage:
		0:
			if not _front_checked:
				_front_checked = true
				_check_picker_by_click()
				_check_settings_by_click()
				_check_credits_by_click()
				_check_card_by_click()
				# The credits leave by queue_free: let them go before the
				# title's own click.
				_wait = SETTLE - 3
				return false
			_check(main.title_screen != null and main.title_screen.visible, "title visible at boot")
			# The front door by mouse too (oss backlog 12 audit, 10/11: the
			# title's rows had no real-click check): a click on the first row,
			# BEGIN SHIFT ONE, starts the shift as ENTER does.
			var title = main.title_screen
			var begin := _game_point(func(p: Vector2) -> bool: return title.row_at(p) == 0)
			_check(begin.x >= 0.0, "the title's first row lies under a point of the screen")
			if begin.x >= 0.0:
				_click_game(begin)
				_check(not main.title_screen.visible, "a click on BEGIN SHIFT ONE begins the shift")
			if main.title_screen.visible:
				main._dismiss_title()
		1:
			if _opening and not _opening_checked:
				if not _opening_clicked:
					_check(main.opening_up(), "the opening scene is up before the first room")
					_opening_clicked = true
					if main.opening_up():
						var scene = main.opening
						_check(scene.visible and scene.highest_line() >= 0, "the opening scene is on screen with a line showing")
						scene.finished.connect(func() -> void: _opening_skipped = scene.ended_by_skip(), CONNECT_ONE_SHOT)
						_click_game(Vector2(320.0, 120.0))
					_wait = SETTLE - 6
					return false
				_opening_checked = true
				_check(_opening_skipped and not main.opening_up(), "a left click on the room ends the opening scene")
				if main.opening_up():
					main.skip_opening()
				_wait = SETTLE - 6
				return false
			if _chip_state == 1:
				_click_the_commit_chip()
				_wait = SETTLE - 6
				return false
			if main.dialogue != null and main.dialogue.visible:
				_tap_enter()
				_wait = SETTLE - 6
				return false
			if not main._dialogue_queue.is_empty():
				main._on_dialogue_dismissed()
				_wait = SETTLE - 6
				return false
			if _chip_state == 0:
				_check(main.dialogue == null or not main.dialogue.visible, "briefing drains on ENTER")
				_open_the_commit_plate()
				return false
			_tap_physical(KEY_B)
		2:
			_check(main.board_ui != null and main.board_ui.visible, "board opens on B")
			var ui: Control = main.board_ui
			var tab_third := _game_point(func(p: Vector2) -> bool: return ui.tab_at(p) == 2)
			var tab_first := _game_point(func(p: Vector2) -> bool: return ui.tab_at(p) == 0)
			_check(tab_third.x >= 0.0, "the third tab lies under a point of the screen")
			_check(tab_first.x >= 0.0, "the first tab lies under a point of the screen")
			if tab_third.x >= 0.0:
				_click_game(tab_third)
				_check(ui.focus_index == 2, "a click on the third tab focuses it")
			if tab_first.x >= 0.0:
				_click_game(tab_first)
				_check(ui.focus_index == 0, "a click on the first tab focuses it")
		3:
			_work_the_shift()
			var ui: Control = main.board_ui
			_pin_slot = String(ui.focus_order[0])
			var offered: Array = ui._offered_nodes(_pin_slot)
			_pin_n = offered.size()
			_check(_pin_n >= 2, "the first slot offers at least two cards (%d)" % _pin_n)
			if _pin_n < 2:
				_stage = 13
				return false
			var target := offered.find("seal_marks")
			if target < 1:
				target = _pin_n - 1
			_pin_node = String(offered[target])
			_pin_row = _game_point(func(p: Vector2) -> bool: return ui.option_at(p) == target)
			_check(_pin_row.x >= 0.0, "entry %d of the first slot lies under a point" % target)
			if _pin_row.x < 0.0:
				_stage = 13
				return false
			_click_game(_pin_row)
			_check(wrapi(ui.option_index, 0, _pin_n) == target,
				"a click picks list entry %d (option_index)" % target)
			_check(not main.board.is_placed(_pin_slot, _pin_node),
				"the first click on that entry pins nothing")
			_click_game(_pin_row)
			var pinned: bool = main.board.is_placed(_pin_slot, _pin_node)
			_check(pinned or not String(ui._refused_line).is_empty(),
				"a second click is ENTER: pins or refuses")
			if pinned:
				_click_game(_pin_row)
				_check(not main.board.is_placed(_pin_slot, _pin_node), "a third click unpins")
		4:
			var ui: Control = main.board_ui
			var before_focus: int = ui.focus_index
			var before_option: int = ui.option_index
			_click_game(Vector2(1, 1))
			_check(ui.focus_index == before_focus and ui.option_index == before_option,
				"a click on an empty board corner changes nothing")
			_check(ui.visible, "the board stays up after a miss-click")
		5:
			_fill_board()
			var ui: Control = main.board_ui
			var file_tab: int = ui.focus_order.find("report")
			_check(file_tab >= 0, "the board has its FILE tab")
			if file_tab < 0:
				_stage = 13
				return false
			var tab_file := _game_point(func(p: Vector2) -> bool: return ui.tab_at(p) == file_tab)
			_check(tab_file.x >= 0.0, "the FILE tab lies under a point")
			if tab_file.x < 0.0:
				_stage = 13
				return false
			_click_game(tab_file)
			_check(ui.focus_index == file_tab, "a click goes to FILE")
			var file_entry := _game_point(func(p: Vector2) -> bool: return ui.option_at(p) == 0)
			_check(file_entry.x >= 0.0, "FILE has an entry to click")
			if file_entry.x >= 0.0:
				_click_game(file_entry)
			_check(main.report_ui != null and main.report_ui.visible, "a click on FILE opens the report")
		6:
			if not _past_guard(main.report_ui):
				_wait = SETTLE - 6
				return false
			var report: Control = main.report_ui
			var before_pick: int = report.selected_index
			var before_armed: bool = report.armed()
			_click_game(Vector2(1, 1))
			_check(report.selected_index == before_pick and report.armed() == before_armed,
				"a click on an empty report corner changes nothing")
			var card_one := _game_point(func(p: Vector2) -> bool: return report.card_at(p) == 1)
			_check(card_one.x >= 0.0, "conclusion 1 lies under a point")
			if card_one.x < 0.0:
				_stage = 13
				return false
			_click_game(card_one)
			_check(report.selected_index == 1, "a click picks conclusion 1")
			# The bar is found before the filing is armed: the arm lasts
			# ARM_MS of real time, and the screen-wide search takes about
			# 1.7 s on the Asus - on a loaded machine it outlasted the arm,
			# and the bar click armed again instead of filing (build 68).
			var bar := _game_point(func(p: Vector2) -> bool: return report.file_bar_at(p))
			_check(bar.x >= 0.0, "the filing bar lies under a point")
			_click_game(card_one)
			_check(report.armed(), "a click on the picked conclusion arms the filing")
			_check(bar.x < 0.0 or report.file_bar_at(bar), "arming leaves the bar where it was found")
			_file_ready = report.has_method("can_file") and bool(report.can_file())
			if bar.x >= 0.0:
				# The filing press waits ARM_SETTLE_MS after the arming one
				# (a double click filed; sweep 11/11): a real wait, since the
				# report reads the clock, not the frames.
				OS.delay_msec(int(report.ARM_SETTLE_MS) + 40)
				_click_game(bar)
			if _file_ready:
				_linger = 0
			else:
				_check(not _file_ready, "the case is not ready to file — bar click refused only")
				_check(main.report_ui != null and main.report_ui.visible,
					"the report stays up when filing is refused")
				_stage = 7
		7:
			# Filed: hold the stamp, then wait the report down (R3-08).
			if main.report_ui != null and main.report_ui.visible and _linger < 600:
				_linger += 1
				_wait = SETTLE - 1
				return false
			_check(main.chapter.flags.has("report_submitted"), "a bar click files the armed report")
			_check(main.report_ui == null or not main.report_ui.visible,
				"the report goes down once filed")
		8:
			if main.dialogue != null and main.dialogue.visible:
				_tap_enter()
				_wait = SETTLE - 6
				return false
			if not main._dialogue_queue.is_empty():
				main._on_dialogue_dismissed()
				_wait = SETTLE - 6
				return false
			main._run_complete = true
			main._offer_final_choice()
			_linger = 0
		9:
			if main.final_choice == null or not main.final_choice.visible:
				_linger += 1
				if _linger > 60:
					_check(false, "the final choice is up")
					_stage = 13
				_wait = SETTLE - 6
				return false
			if not _past_guard(main.final_choice):
				_wait = SETTLE - 6
				return false
			_first_open_card = 0
			for i in main.final_choice.choices.size():
				if not bool((main.final_choice.choices[i] as Dictionary).get("locked", false)):
					_first_open_card = i
					break
			var choice: CanvasLayer = main.final_choice
			var before_index: int = choice.index
			_click_game(Vector2(1, 1))
			_check(choice.index == before_index,
				"a click on an empty final-choice corner changes nothing")
			var card_pt := _game_point(func(p: Vector2) -> bool: return choice.card_at(p) == _first_open_card)
			_check(card_pt.x >= 0.0, "the first open card lies under a point")
			if card_pt.x < 0.0:
				_stage = 13
				return false
			_click_game(card_pt)
			_check(choice.index == _first_open_card, "a click considers the first open card")
			_click_game(card_pt)
			_check(not main._ending.is_empty(), "a second click commits the choice to Main")
			_stage = 13
			return false
		14:
			if main.saves != null:
				main.saves.clear_saves()
			if main.progress != null and main.progress.has_method("clear"):
				main.progress.clear()
			if _failures.is_empty():
				print("MOUSE_CERT PASSED: board, report and final choice on real mouse dispatch")
				quit(0)
			else:
				for failure in _failures:
					print("MOUSE_CERT FAIL " + failure)
				print("MOUSE_CERT FAILED: %d problems" % _failures.size())
				quit(1)
			return true
	_stage += 1
	return false


## A first visit's first screen by mouse (oss backlog 12 audit, 10/11): the
## language picker's own click handling, on a picker added over the game
## (Main's configure_for_test turns its picker off, so Main's routing to it -
## language_picker_open() and its signal - is NOT covered here). A first
## click on a row selects it and chooses nothing (that click may be the one
## that focuses a web canvas, QA 21/10); a second click on it chooses it.
func _check_picker_by_click() -> void:
	var picker = load("res://scripts/ui/language_picker.gd").new()
	root.add_child(picker)
	if picker.get_node_or_null("Root") == null:
		picker._ready()
	var offered: Array = preload("res://scripts/app/settings_service.gd").LANGUAGES
	picker.configure(offered, "en")
	var got: Array = []
	picker.chosen.connect(func(code: String) -> void: got.append(code))
	var row := 2
	# The code the third row must stand for, from the list itself (review).
	var expected := String((offered[row] as Dictionary).get("code", ""))
	var at := _game_point(func(p: Vector2) -> bool: return picker.row_at(p) == row)
	_check(at.x >= 0.0, "the language picker's third row lies under a point of the screen")
	if at.x >= 0.0:
		_click_game(at)
		_check(picker.selected == row and got.is_empty(), "a first click on a language selects it and chooses nothing")
		_click_game(at)
		_check(got == [expected], "a second click on it chooses it (%s)" % [got])
	if is_instance_valid(picker):
		root.remove_child(picker)
		picker.free()
	TranslationServer.set_locale("en")


## The settings by mouse (oss backlog 12 audit, 10/11): their clicks take a
## path of their own (pause_menu._input sets `selected` directly; a right
## click goes back). Opened over the title as ESC opens them there.
func _check_settings_by_click() -> void:
	var menu = main.pause_menu
	_check(menu != null, "the settings menu exists")
	if menu == null:
		return
	menu.open(true)
	var row := 1
	var at := _game_point(func(p: Vector2) -> bool: return menu.row_at(p) == row and menu.track_fraction(p) < 0.0)
	_check(at.x >= 0.0, "the settings' second row lies under a point of the screen")
	if at.x >= 0.0:
		_click_game(at)
		_check(menu.selected == row, "a click on the settings' second row selects it")
	_click_game(Vector2(320, 180), MOUSE_BUTTON_RIGHT)
	_check(not menu.visible, "a right click closes the settings, as ESC does")
	if menu.visible:
		menu.close()


## The first COMMIT by mouse (oss backlog 12 audit, 10/11: the chip shares
## the key's path - dialogue_panel.gd, accept or a click on
## confirm_chip_rect() - but no real click had pressed it). E at seal C-17
## asks the commit question, as test_accessibility_contract does.
func _open_the_commit_plate() -> void:
	_chip_state = 2
	if main.dialogue == null or not main.has_method("_on_interaction_requested"):
		_check(false, "the commit plate can be asked for")
		return
	_chip_actions_before = int(main.chapter.action_count)
	main._focused_target = "seal_c17"
	main._on_interaction_requested("seal_c17")
	var asking: bool = main.dialogue.visible and bool(main.dialogue.awaiting_confirmation)
	_check(asking, "E at the seal asks the commit question")
	if asking:
		_chip_state = 1


## Once the words are out and the open guard has passed, a click on the
## ENTER chip commits, as ENTER does.
func _click_the_commit_chip() -> void:
	var panel = main.dialogue
	# A plate that never settles (a stuck hold beat: is_revealing() stays
	# true) must fail the cert, not hang it (review 10/11).
	_chip_ticks += 1
	if _chip_ticks > CHIP_TICKS_MAX:
		_check(false, "the commit plate settles within %d ticks" % CHIP_TICKS_MAX)
		_chip_state = 2
		return
	if panel.is_revealing():
		panel._finish_reveal()
		return
	if not _past_guard(panel):
		return
	_chip_state = 2
	var chip := _game_point(func(p: Vector2) -> bool: return panel.confirm_chip_rect().has_point(p))
	_check(chip.x >= 0.0, "the commit plate's ENTER chip lies under a point of the screen")
	if chip.x < 0.0:
		return
	_click_game(chip)
	_check(not bool(panel.awaiting_confirmation), "a click on the ENTER chip answers the plate")
	_check(int(main.chapter.action_count) == _chip_actions_before + 1,
		"...and commits the action (%d -> %d)" % [_chip_actions_before, int(main.chapter.action_count)])


## A shift's card by mouse (oss backlog 12 audit, 10/11): the card's own
## click handling, on a card presented as Main presents it (Main's
## configure_for_test turns its cards off, so Main's card flow is NOT covered
## here). A click lifts it. The card is then taken away so its fade cannot
## cover the title's own click.
func _check_card_by_click() -> void:
	var card = load("res://scripts/ui/chapter_card.gd").new()
	root.add_child(card)
	card.present("SHIFT ONE", String(main.content.get("title", "")), String(main.content.get("central_question", "")))
	_check(not bool(card.get("_leaving")), "a shift's card stands until it is answered")
	_click_game(Vector2(320, 180))
	_check(bool(card.get("_leaving")), "a click lifts a shift's card")
	if is_instance_valid(card):
		root.remove_child(card)
		card.queue_free()


## The credits by mouse (oss backlog 12 audit, 10/11): a click on the title's
## corner opens them, a click anywhere leaves them.
func _check_credits_by_click() -> void:
	var title = main.title_screen
	if title == null or not title.has_method("credits_hint_at"):
		_check(false, "the title has a credits corner")
		return
	var corner := _game_point(func(p: Vector2) -> bool: return title.credits_hint_at(p))
	_check(corner.x >= 0.0, "the title's credits corner lies under a point of the screen")
	if corner.x < 0.0:
		return
	_click_game(corner)
	var credits = main.get("_credits")
	_check(credits != null and is_instance_valid(credits), "a click on the credits corner opens the credits")
	if credits == null or not is_instance_valid(credits):
		return
	_click_game(Vector2(320, 180))
	_check(credits.is_queued_for_deletion(), "a click anywhere leaves the credits")


func _check(ok: bool, what: String) -> void:
	print("MOUSE_CERT %s%s" % ["ok " if ok else "FAIL ", what])
	if not ok:
		_failures.append(what)


func _past_guard(panel: Object, slack_ms: int = 50) -> bool:
	if panel == null:
		return false
	return Time.get_ticks_msec() - int(panel.get("_opened_msec")) >= int(panel.OPEN_GUARD_MS) + slack_ms


func _game_point(test: Callable) -> Vector2:
	for y in range(0, 360, 3):
		for x in range(0, 640, 3):
			var p := Vector2(x, y)
			if test.call(p):
				return p
	return Vector2(-1, -1)


func _window_point(game: Vector2) -> Vector2:
	return root.get_final_transform() * game


func _click_game(game: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var win := _window_point(game)
	var motion := InputEventMouseMotion.new()
	motion.position = win
	motion.global_position = win
	Input.parse_input_event(motion)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = win
		click.global_position = win
		Input.parse_input_event(click)
	# Parsed events wait for the next frame's flush; the check that follows a
	# click reads the state now, so the click is dispatched now.
	Input.flush_buffered_events()


func _tap_enter() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = pressed
		Input.parse_input_event(event)


func _tap_physical(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)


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
			if not main.evidence.slots_for(evidence_id).has(slot_id):
				continue
			if main.board.place_node(slot_id, String(node_def.get("id", ""))):
				counted += 1
