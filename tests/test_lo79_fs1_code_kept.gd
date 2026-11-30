extends RefCounted

## Batch 79 (written by Claude, Game Lab, from the spec before Cursor's run;
## System HP 30/11 23:3x, findings B99 and B111).
## The FS1 code a player earns on the demo's end card is the only way the
## studio counts strangers who finish shift one. Today a new game (R twice on
## the end card, R twice in the pause menu, NEW GAME on the title) forgets it
## for good. The question this answers: can a player who finished shift one
## still find the code to send it?
##
## Spec:
## - ProgressService.last_shift_one_code(): the last valid FS1 code recorded by
##   record_shift_one_code(). forget_shift_one_code() still empties
##   shift_one_code() (a new filing needs a new code) but leaves the last one.
## - it is written to progress.json under "last_shift_one_code" and read back;
##   a file from an earlier build (only "shift_one_code") answers that code;
##   garbage under the key is no code and does not stop the load.
## - a later valid code replaces it; clear() empties it.
## - in the demo, main.stored_completion_code() answers the last FS1 code when
##   no full-run code is kept, so the pause menu (and SETTINGS on the title)
##   shows it and its O opens the form with it.
## - a new game by any route keeps it: R twice on the end card, the pause
##   menu's restart_requested, _restart_run() itself.
## - the next filing in the new game still gets its own code, and that code
##   becomes the last one.
## - outside the demo stored_completion_code() is as before.

const Demo := preload("res://tests/test_demo_shift1.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const FS1 := Demo.FS1
const CODE_A := "FS1-KGSG-743A"

var _d = null


func run(a) -> void:
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._read_chapter_ids(a)
	InputGlyphs.pad = false
	_service(a)
	_d._pin(1)
	_end_card_r_twice(a)
	_pause_menu_restart(a)
	_next_run_gets_its_own_code(a)
	_d._pin(0)
	_full_game_unchanged(a)
	_d._pin(-1)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")


func _last(p) -> String:
	if p == null or not p.has_method("last_shift_one_code"):
		return "<no last_shift_one_code()>"
	return String(p.call("last_shift_one_code"))


# ------------------------------------------------------- progress service

func _service(a) -> void:
	var path := "user://test_lo79_progress_%d.json" % Time.get_ticks_usec()
	var p = ProgressService.new(path)
	a.is_true(p.has_method("last_shift_one_code"), "ProgressService answers last_shift_one_code()")
	a.equals(_last(p), "", "service: no last code at first")
	p.call("record_shift_one_code", "FRG-8000-0181")
	a.equals(_last(p), "", "service: a full-run code is not a last shift-one code")
	p.call("record_shift_one_code", "FS1-KGSG-743B")
	a.equals(_last(p), "", "service: a code with a bad check is not kept as the last one")
	p.call("record_shift_one_code", CODE_A)
	a.equals(_last(p), CODE_A, "service: a recorded FS1 code is the last one")
	p.call("forget_shift_one_code")
	a.equals(String(p.call("shift_one_code")), "", "service: forget still empties the current code")
	a.equals(_last(p), CODE_A, "service: ...and leaves the last one")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	a.is_true(typeof(raw) == TYPE_DICTIONARY, "service: progress.json is written")
	if typeof(raw) == TYPE_DICTIONARY:
		a.equals(String((raw as Dictionary).get("last_shift_one_code", "")), CODE_A, "service: ...under the key last_shift_one_code")
		a.is_true(not (raw as Dictionary).has("shift_one_code"), "service: ...with no shift_one_code key after the forget")
	var again = ProgressService.new(path)
	again.load_progress()
	a.equals(_last(again), CODE_A, "service: the last code is read back after a restart")
	a.equals(String(again.call("shift_one_code")), "", "service: ...and the current code stays empty")
	again.clear()
	a.equals(_last(again), "", "service: clear() empties the last code")

	# A file from an earlier build: only shift_one_code.
	var old_path := "user://test_lo79_progress_old_%d.json" % Time.get_ticks_usec()
	var f := FileAccess.open(old_path, FileAccess.WRITE)
	f.store_string("{\"endings_seen\": [], \"shift_one_code\": \"%s\"}" % CODE_A)
	f.close()
	var old = ProgressService.new(old_path)
	a.equals(old.load_progress().get("ok"), true, "old file: loads")
	a.equals(String(old.call("shift_one_code")), CODE_A, "old file: the current code is read as before")
	a.equals(_last(old), CODE_A, "old file: ...and is the last code too")
	old.clear()

	# Garbage under the new key.
	for junk in ["7", "\"FS1-KGSG-743B\"", "\"FRG-8000-0181\"", "[]"]:
		var bad_path := "user://test_lo79_progress_bad_%d.json" % Time.get_ticks_usec()
		var b := FileAccess.open(bad_path, FileAccess.WRITE)
		b.store_string("{\"endings_seen\": [], \"last_shift_one_code\": %s}" % junk)
		b.close()
		var bad = ProgressService.new(bad_path)
		a.equals(bad.load_progress().get("ok"), true, "garbage %s under last_shift_one_code still loads" % junk)
		a.equals(_last(bad), "", "garbage %s: ...as no code" % junk)
		bad.clear()

	# A progress file with no code keeps its old shape.
	var fresh = ProgressService.new("user://test_lo79_progress_none_%d.json" % Time.get_ticks_usec())
	fresh.record_milestone(ProgressService.BEGAN)
	var plain: Variant = JSON.parse_string(FileAccess.get_file_as_string(fresh._path))
	a.is_true(typeof(plain) == TYPE_DICTIONARY and not (plain as Dictionary).has("last_shift_one_code"),
		"a progress file with no code has no last_shift_one_code key")
	fresh.clear()


# ------------------------------------------------------------- the demo

## Boot the demo on `root`, file shift one with report `index`, stop on the end
## card. Returns [main, code]; main is detached so a restart does not reload.
func _card(a, root: String, index: int, tag: String) -> Array:
	var main = _d._boot(a, root)
	if main == null:
		return [null, ""]
	main._dismiss_title()
	_d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[index] as Dictionary).get("id", "")))
	var card: Dictionary = _d._pump_to_card(main)
	var found := RegEx.create_from_string(FS1).search(String(card.get("body", "")))
	a.is_true(found != null, "[%s] the demo card shows an FS1 code" % tag)
	a.is_true(main._demo_end_up, "[%s] the demo end card is up" % tag)
	_d._detach(main)
	main.dialogue._finish_reveal()
	main.dialogue._veiling = false
	return [main, found.get_string() if found != null else ""]


func _end_card_r_twice(a) -> void:
	var root := "user://saves_test_lo79_card_%d" % Time.get_ticks_usec()
	var got := _card(a, root, 1, "card")
	var main = got[0]
	if main == null:
		return
	var code := String(got[1])
	a.equals(_last(main.progress), code, "card: the code on the card is the last code")
	a.equals(String(main.stored_completion_code()), code, "card: the demo's stored code is that FS1 code")
	main._unhandled_input(_d._key(KEY_R))
	main._unhandled_input(_d._key(KEY_R))
	a.equals(main.progress.consume_replay_request(), {"chapter_index": 0, "pillars": []}, "card: R twice asks for a new game")
	a.equals(String(main.saves.peek_chapter_id().get("chapter_id", "")), "", "card: ...and clears the save")
	a.equals(String(main.progress.call("shift_one_code")), "", "card: ...and the run's own code, as before")
	a.equals(_last(main.progress), code, "card: the code the player earned is still kept after R twice")
	a.equals(String(main.stored_completion_code()), code, "card: ...and the pause menu would show it")
	var disk = ProgressService.new(root + "_progress.json")
	disk.load_progress()
	a.equals(_last(disk), code, "card: ...and it is on disk, so a reload keeps it")
	a.is_true(String(main.form_url(code, "")).contains(code), "card: the form address carries that code")
	_d._cleanup(main)


func _pause_menu_restart(a) -> void:
	var root := "user://saves_test_lo79_pause_%d" % Time.get_ticks_usec()
	var got := _card(a, root, 1, "pause")
	var main = got[0]
	if main == null:
		return
	var code := String(got[1])
	a.is_true(main.pause_menu != null and main.pause_menu.has_signal("restart_requested"), "pause: the menu has restart_requested")
	main.pause_menu.restart_requested.emit()
	a.equals(main.progress.consume_replay_request(), {"chapter_index": 0, "pillars": []}, "pause: the menu's restart asks for a new game")
	a.equals(_last(main.progress), code, "pause: the earned code is still kept after the menu's new game")
	a.equals(String(main.stored_completion_code()), code, "pause: ...and is what the menu is stamped with")
	main.pause_menu.completion_code = main.stored_completion_code()
	a.equals(String(main.pause_menu.completion_code), code, "pause: the menu carries the FS1 code")
	_d._cleanup(main)


func _next_run_gets_its_own_code(a) -> void:
	var root := "user://saves_test_lo79_next_%d" % Time.get_ticks_usec()
	var got := _card(a, root, 1, "next/first")
	var first = got[0]
	if first == null:
		return
	var code := String(got[1])
	first._restart_run()
	a.equals(_last(first.progress), code, "next: _restart_run() keeps the last code")
	_d._shutdown(first)
	# The next boot, as after the scene reload: the new game, before any filing.
	var second = _d._boot(a, root)
	if second == null:
		return
	a.equals(String(second.stored_completion_code()), code, "next: the new game still knows the earlier code before any filing")
	a.equals(String(second.progress.call("shift_one_code")), "", "next: ...and has no code of its own yet")
	_d._shutdown(second)
	var got2 := _card(a, root, 0, "next/second")
	var third = got2[0]
	if third == null:
		return
	var code2 := String(got2[1])
	a.is_true(code2 != "" and code2 != code, "next: a different filing in the new game gets its own code (%s then %s)" % [code, code2])
	a.equals(String(third.progress.call("shift_one_code")), code2, "next: ...kept as the run's code")
	a.equals(_last(third.progress), code2, "next: ...and it replaces the last code")
	a.equals(String(third.stored_completion_code()), code2, "next: ...which the pause menu now shows")
	_d._cleanup(third)


# --------------------------------------------------------- the full game

func _full_game_unchanged(a) -> void:
	var root := "user://saves_test_lo79_full_%d" % Time.get_ticks_usec()
	var main = _d._boot(a, root)
	if main == null:
		return
	main.progress.call("record_shift_one_code", CODE_A)
	a.equals(String(main.stored_completion_code()), "", "full game: an FS1 code is not the stored completion code")
	_d._cleanup(main)
