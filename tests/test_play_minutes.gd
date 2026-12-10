extends RefCounted

## T25 (10/12, System Asus approved T24 option 4): how long did a stranger
## play shift one? The demo counts the minutes it was really played and the
## feedback form's link carries them in a box of its own, prefilled. The code
## format does not change, so every code already given out still checks.
##
## Spec (docs/reviews/T24-play-time.md items 4 and 10):
## - ProgressService keeps a running count of shift one's play (ms), saved in
##   progress.json at each whole minute, so a reload keeps it; at
##   record_shift_one_code() it is frozen as whole minutes, rounded up, paired
##   with that (last) code, and the running count starts again from 0. A code
##   recorded again (the end card's retry) keeps its minutes.
## - Main counts in clock_frame(): only in the demo, on shift one, after it
##   began (the controls came on), while no FS1 code is kept for this run
##   (REPORT FILED ends it); never while the tree is paused or across a gap
##   over AWAY_GAP_MS (a hidden tab). A new game starts the count at 0.
## - Main.form_url(run, progress, minutes, entry): the minutes go in as
##   "&<entry>=<n>" only when the entry is set, the run code is an FS1 code
##   and n >= 1. FORM_MINUTES_ENTRY is "" until Minh adds the question, and
##   then the address is exactly what it was before. Store builds: no form.
## - The card's O and the pause menu's O send the minutes of the code they
##   send, when that code is the last kept FS1 code.

const Demo := preload("res://tests/test_demo_shift1.gd")
const RoundTrip := preload("res://tests/test_save_round_trip.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const CODE_A := "FS1-KGSG-743A"
const ENTRY := "entry.424242"

var _d = null
var _main_script: Script = null


## Main.form_url, called by name so the suite still runs (red) on a build
## whose form_url takes two arguments.
func _url(args: Array) -> String:
	var got: Variant = _main_script.callv("form_url", args)
	return String(got) if typeof(got) == TYPE_STRING else "<no answer>"


func run(a) -> void:
	_main_script = load("res://scripts/app/main.gd")
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._read_chapter_ids(a)
	_service(a)
	_form_url(a)
	_d._pin(1)
	_demo_counts(a)
	_restart_starts_again(a)
	_card_and_pause_send_minutes(a)
	_review_fixes(a)
	_focus_blink(a)
	_d._pin(0)
	_full_game_does_not_count(a)
	_d._pin(-1)
	TranslationServer.set_locale("en")


func _has(p, method: String, a) -> bool:
	var ok: bool = p != null and p.has_method(method)
	a.is_true(ok, "ProgressService answers %s()" % method)
	return ok


# ------------------------------------------------------- progress service

func _service(a) -> void:
	var path := "user://test_play_minutes_%d.json" % Time.get_ticks_usec()
	var p = ProgressService.new(path)
	if not (_has(p, "add_shift_one_play", a) and _has(p, "shift_one_play_ms", a)
			and _has(p, "shift_one_minutes", a) and _has(p, "reset_shift_one_play", a)):
		return
	a.equals(int(p.shift_one_play_ms()), 0, "service: nothing played at first")
	a.equals(int(p.shift_one_minutes()), -1, "service: no minutes known before a code")
	p.add_shift_one_play(30000)
	p.add_shift_one_play(-500)
	a.equals(int(p.shift_one_play_ms()), 30000, "service: play adds up; a negative step adds nothing")
	var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	a.is_true(before == null or not (before as Dictionary).has("shift_one_play_ms"),
		"service: under a whole minute nothing is written yet")
	p.add_shift_one_play(31000)
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	a.is_true(typeof(raw) == TYPE_DICTIONARY and int((raw as Dictionary).get("shift_one_play_ms", -1)) == 61000,
		"service: crossing a whole minute writes the running count")
	var reloaded = ProgressService.new(path)
	reloaded.load_progress()
	a.equals(int(reloaded.shift_one_play_ms()), 61000, "service: a reload keeps the running count")

	reloaded.record_shift_one_code(CODE_A)
	a.equals(int(reloaded.shift_one_minutes()), 2, "service: 61 s is frozen as 2 minutes (rounded up) at the code")
	a.equals(int(reloaded.shift_one_play_ms()), 0, "service: ...and the running count starts again")
	reloaded.add_shift_one_play(5000)
	reloaded.record_shift_one_code(CODE_A)
	a.equals(int(reloaded.shift_one_minutes()), 2, "service: the same code recorded again keeps its minutes")
	var again = ProgressService.new(path)
	again.load_progress()
	a.equals(int(again.shift_one_minutes()), 2, "service: the frozen minutes are read back after a restart")
	again.forget_shift_one_code()
	a.equals(int(again.shift_one_minutes()), 2, "service: forget keeps the last code's minutes, as it keeps the code")
	again.add_shift_one_play(90000)
	again.reset_shift_one_play()
	a.equals(int(again.shift_one_play_ms()), 0, "service: reset_shift_one_play() empties the running count")
	again.clear()
	a.equals(int(again.shift_one_minutes()), -1, "service: clear() forgets the minutes")
	a.equals(int(again.shift_one_play_ms()), 0, "service: clear() empties the running count")

	# A code recorded with nothing counted has no minutes (not 0).
	var zero = ProgressService.new("user://test_play_minutes_zero_%d.json" % Time.get_ticks_usec())
	zero.record_shift_one_code(CODE_A)
	a.equals(int(zero.shift_one_minutes()), -1, "service: a code with no play counted has no minutes")
	zero.clear()

	# Garbage on disk loads as nothing.
	for junk in ["\"7\"", "-5", "1.5", "[]", "99999999999"]:
		var bad_path := "user://test_play_minutes_bad_%d.json" % Time.get_ticks_usec()
		var f := FileAccess.open(bad_path, FileAccess.WRITE)
		f.store_string("{\"endings_seen\": [], \"shift_one_play_ms\": %s, \"shift_one_minutes\": %s}" % [junk, junk])
		f.close()
		var bad = ProgressService.new(bad_path)
		a.equals(bad.load_progress().get("ok"), true, "garbage %s still loads" % junk)
		a.equals(int(bad.shift_one_play_ms()), 0, "garbage %s: no running count" % junk)
		a.equals(int(bad.shift_one_minutes()), -1, "garbage %s: no minutes" % junk)
		bad.clear()

	# A file with no play keeps its old shape.
	var fresh = ProgressService.new("user://test_play_minutes_none_%d.json" % Time.get_ticks_usec())
	fresh.record_milestone(ProgressService.BEGAN)
	var plain: Variant = JSON.parse_string(FileAccess.get_file_as_string(fresh._path))
	a.is_true(typeof(plain) == TYPE_DICTIONARY and not (plain as Dictionary).has("shift_one_play_ms")
		and not (plain as Dictionary).has("shift_one_minutes"), "a progress file with no play has neither key")
	fresh.clear()


# ---------------------------------------------------------------- form_url

func _form_url(a) -> void:
	a.is_true(_main_script.get_script_constant_map().has("FORM_MINUTES_ENTRY"), "Main has FORM_MINUTES_ENTRY")
	var consts: Dictionary = _main_script.get_script_constant_map()
	a.equals(String(consts.get("FORM_MINUTES_ENTRY", "<missing>")), "",
		"FORM_MINUTES_ENTRY is empty until Minh adds the form question")
	var old := String(_url([CODE_A, ""]))
	a.is_true(old.contains(CODE_A), "the form address carries the code as before")
	a.equals(String(_url([CODE_A, "", 7])), old,
		"with the entry empty, minutes leave the address exactly as it was")
	a.equals(String(_url([CODE_A, "", 7, ""])), old, "...also when the empty entry is passed")
	a.equals(String(_url([CODE_A, "", 7, ENTRY])), old + "&" + ENTRY + "=7",
		"with an entry, an FS1 code carries its minutes")
	a.equals(String(_url([CODE_A, "", -1, ENTRY])), old, "unknown minutes (-1) are left out")
	a.equals(String(_url([CODE_A, "", 0, ENTRY])), old, "0 minutes are left out")
	var frg := "FRG-8000-0180"
	a.equals(String(_url([frg, "", 7, ENTRY])), String(_url([frg, ""])),
		"a full-run code carries no shift-one minutes")
	var fp1 := "FP1-0000-0000"
	a.is_true(not String(_url(["", fp1, 7, ENTRY])).contains(ENTRY),
		"a progress code alone carries no minutes")
	SettingsService.portal_forced = 1
	a.equals(String(_url([CODE_A, "", 7, ENTRY])), "", "a store build has no form, minutes or not")
	SettingsService.portal_forced = -1
	SettingsService.epic_forced = 1
	a.equals(String(_url([CODE_A, "", 7, ENTRY])), "", "...nor the Epic build")
	SettingsService.epic_forced = -1


# ------------------------------------------------------------- the game

func _boot_in_play(a, root: String):
	var rt = RoundTrip.new()
	var main = _d._boot(a, root)
	if main == null:
		return null
	if not main.has_method("clock_frame"):
		a.is_true(false, "Main has clock_frame()")
		return null
	main._dismiss_title()
	rt._read_every_line(main)
	return main


func _tick(main, from_ms: int, frames: int, step: int, paused := false) -> int:
	var t := from_ms
	for _i in frames:
		t += step
		main.clock_frame(t, paused)
	return t


func _demo_counts(a) -> void:
	var root := "user://saves_test_play_minutes_count_%d" % Time.get_ticks_usec()
	var main = _boot_in_play(a, root)
	if main == null:
		return
	if not _has(main.progress, "shift_one_play_ms", a):
		_d._cleanup(main)
		return
	var start: int = int(main.progress.shift_one_play_ms())
	var t := Time.get_ticks_msec() + 1000
	main.clock_frame(t, false)  # the first call only sets the clock
	t = _tick(main, t, 100, 100)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 10000, "demo: 100 frames of 100 ms in play count 10 s")
	t = _tick(main, t, 50, 100, true)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 10000, "demo: paused time does not count")
	t = _tick(main, t, 1, 5000)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 10000, "demo: a gap over AWAY_GAP_MS (hidden tab) does not count")
	t = _tick(main, t, 1, 250)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 10250, "demo: a 250 ms frame still counts")
	main.progress.add_shift_one_play(50000)  # past a minute, as a real shift would be
	_d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
	var card: Dictionary = _d._pump_to_card(main)
	a.is_true(main._demo_end_up, "demo: the end card is up")
	var code := String(main.progress.last_shift_one_code())
	a.is_true(not code.is_empty() and String(card.get("body", "")).contains(code), "demo: the card's code is the kept code")
	a.equals(int(main.progress.shift_one_minutes()), 2, "demo: 60.25 s of play is frozen as 2 minutes at the code")
	var after: int = int(main.progress.shift_one_play_ms())
	_tick(main, t, 100, 100)
	a.equals(int(main.progress.shift_one_play_ms()), after, "demo: after REPORT FILED nothing more counts")
	a.equals(int(main.progress.shift_one_minutes()), 2, "demo: ...and the minutes stay")
	_d._cleanup(main)


func _restart_starts_again(a) -> void:
	var root := "user://saves_test_play_minutes_restart_%d" % Time.get_ticks_usec()
	var main = _boot_in_play(a, root)
	if main == null:
		return
	if not _has(main.progress, "shift_one_play_ms", a):
		_d._cleanup(main)
		return
	var t := Time.get_ticks_msec() + 1000
	main.clock_frame(t, false)
	_tick(main, t, 30, 100)
	a.is_true(int(main.progress.shift_one_play_ms()) > 0, "restart: play counted before the new game")
	_d._detach(main)
	main._restart_run()
	a.equals(int(main.progress.shift_one_play_ms()), 0, "restart: a new game starts the count at 0")
	var disk = ProgressService.new(root + "_progress.json")
	disk.load_progress()
	a.equals(int(disk.shift_one_play_ms()), 0, "restart: ...on disk too")
	_d._cleanup(main)


func _card_and_pause_send_minutes(a) -> void:
	var root := "user://saves_test_play_minutes_send_%d" % Time.get_ticks_usec()
	var main = _boot_in_play(a, root)
	if main == null:
		return
	if not ("form_minutes_entry" in main):
		a.is_true(false, "Main has form_minutes_entry (the entry the game uses; FORM_MINUTES_ENTRY by default)")
		_d._cleanup(main)
		return
	a.equals(String(main.form_minutes_entry), "", "send: the game's entry starts as FORM_MINUTES_ENTRY (empty)")
	main.progress.add_shift_one_play(185000)  # 3 min 5 s -> 4
	_d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
	_d._pump_to_card(main)
	_d._detach(main)
	main.dialogue._finish_reveal()
	main.dialogue._veiling = false
	var code := String(main.progress.last_shift_one_code())
	var opened: Array = []
	main.form_opener = func(url: String) -> bool:
		opened.append(url)
		return true

	main._on_card_form_requested()
	a.equals(opened.size(), 1, "send: O on the card opens one address")
	if opened.size() == 1:
		a.equals(String(opened[0]), String(_url([code, ""])),
			"send: with the entry empty the card's address is the same as before")
	main.form_minutes_entry = ENTRY
	main._on_card_form_requested()
	if opened.size() == 2:
		a.is_true(String(opened[1]).ends_with("&" + ENTRY + "=4"), "send: with an entry, the card's address carries 4 minutes")
	main.pause_menu.completion_code = main.stored_completion_code()
	main.pause_menu.progress_code = main.progress_code()
	main._on_pause_form_requested()
	if opened.size() == 3:
		a.is_true(String(opened[2]).contains(code) and String(opened[2]).contains("&" + ENTRY + "=4"),
			"send: the pause menu's O sends the same code with its minutes")
	main.form_minutes_entry = ""
	_d._cleanup(main)


func _full_game_does_not_count(a) -> void:
	var root := "user://saves_test_play_minutes_full_%d" % Time.get_ticks_usec()
	var main = _boot_in_play(a, root)
	if main == null:
		return
	if not _has(main.progress, "shift_one_play_ms", a):
		_d._cleanup(main)
		return
	var t := Time.get_ticks_msec() + 1000
	main.clock_frame(t, false)
	_tick(main, t, 50, 100)
	a.equals(int(main.progress.shift_one_play_ms()), 0, "full game: nothing is counted (the form box is the demo's)")
	_d._cleanup(main)


## Fresh review of T25 (10/12): time with the window or the game frame out of
## focus is not play (alt-tab, or a click on the itch page: keys stop reaching
## the game); a store demo has no form, so it counts nothing; the title over
## the shift counts nothing.
func _review_fixes(a) -> void:
	var root := "user://saves_test_play_minutes_review_%d" % Time.get_ticks_usec()
	var main = _boot_in_play(a, root)
	if main == null:
		return
	if not _has(main.progress, "shift_one_play_ms", a):
		_d._cleanup(main)
		return
	var start: int = int(main.progress.shift_one_play_ms())
	var t := Time.get_ticks_msec() + 1000
	main.clock_frame(t, false)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	t = _tick(main, t, 50, 100)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 0, "review: out of focus, nothing counts")
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	# T25c: the first gap after focus returns began while away, so it is not
	# play: 50 frames of 100 ms count 49 of them.
	t = _tick(main, t, 50, 100)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 4900, "review: back in focus, play counts again")
	main._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	t = _tick(main, t, 50, 100)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 4900, "review: window focus out counts nothing either")
	main._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	main.title_screen.show()
	t = _tick(main, t, 50, 100)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 4900, "review: with the title over the shift nothing counts")
	main.title_screen.hide()
	SettingsService.portal_forced = 1
	t = _tick(main, t, 50, 100)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 4900, "review: a store demo (no form) counts nothing")
	SettingsService.portal_forced = -1
	_tick(main, t, 10, 100)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 5900, "review: the web demo counts again")
	_d._cleanup(main)


## T25b (Copilot CP-T25, finding 1): focus lost and back again between two
## clock frames (alt-tab and back inside 250 ms of frames) is away time; the
## frame after it must not count the gap, though the window is focused again.
func _focus_blink(a) -> void:
	var root := "user://saves_test_play_minutes_blink_%d" % Time.get_ticks_usec()
	var main = _boot_in_play(a, root)
	if main == null:
		return
	if not _has(main.progress, "shift_one_play_ms", a):
		_d._cleanup(main)
		return
	var start: int = int(main.progress.shift_one_play_ms())
	var t := Time.get_ticks_msec() + 1000
	main.clock_frame(t, false)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	t += 200
	main.clock_frame(t, false)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 0,
		"blink: a focus-out and focus-in between two frames: that 200 ms is not play")
	main._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	main._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	t += 100
	main.clock_frame(t, false)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 0, "blink: ...the window's focus too")
	t += 100
	main.clock_frame(t, false)
	a.equals(int(main.progress.shift_one_play_ms()) - start, 100, "blink: the next whole frame in focus counts again")
	# T25c (Copilot CP-T25b): a frame runs while unfocused, then focus comes
	# back, then the next frame. The gap since the unfocused frame was hidden.
	for pair in [[Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_IN],
			[Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_IN]]:
		var had: int = int(main.progress.shift_one_play_ms())
		main._notification(pair[0])
		t += 100
		main.clock_frame(t, false)
		main._notification(pair[1])
		t += 200
		main.clock_frame(t, false)
		a.equals(int(main.progress.shift_one_play_ms()) - had, 0,
			"blink: unfocused frame, focus back, next frame: the hidden 200 ms is not play (%d)" % pair[0])
		t += 100
		main.clock_frame(t, false)
		a.equals(int(main.progress.shift_one_play_ms()) - had, 100,
			"blink: ...and the frame after that counts again (%d)" % pair[0])
	_d._cleanup(main)



## T25b finding 2 (the real DisplayKeys._process loop) cannot run here: the
## suite runs inside SceneTree._initialize, where no node is inside the tree,
## so DisplayKeys._process returns before it calls the clock. It is checked
## by the real run instead: tools/playtest_run.gd -- --demo, stage 30, asserts
## that real frames through DisplayKeys counted shift one (RUN_CERT DEMO).
