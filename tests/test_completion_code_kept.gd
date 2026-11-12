extends RefCounted

## A finished player can see the FRG code again (batch 16, task 2; written by
## Claude from the brief before Cursor's change). On build 74's web export the
## code lived only in memory while the last card was up: after a reload it was
## shown nowhere, and the save was gone. Now the code is kept with the
## player's progress (progress.json) from the moment the run resolves, and the
## pause menu and the title's SETTINGS show it beside the progress code - the
## same string every time, a later finished run's code in its place, nothing
## before a run has ended, nothing on the portal build.

const ProgressService := preload("res://scripts/app/progress_service.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const CompletionCode := preload("res://scripts/app/completion_code.gd")
const EndingFlow := preload("res://tests/test_run_ending_flow.gd")
const RoundTrip := preload("res://tests/test_save_round_trip.gd")
const LOCALES := ["en", "vi", "es", "pt_BR", "fr", "de", "ru", "zh_CN", "ja"]
const BAND := Rect2(36, 20, 568, 42)
const FRG := "FRG-[0-9A-Z]{4}-[0-9A-Z]{4}"
const NEW_HINT := "Note it down, then type it into the feedback form on the game's page."
const PROGRESS_HINT := "Stopping here is fine: note it down, then type it into the feedback form on the game's page."


func run(a) -> void:
	SettingsService.portal_forced = 0
	_service(a)
	_old_files(a)
	_the_run(a)
	_layout(a)
	SettingsService.portal_forced = -1
	TranslationServer.set_locale("en")


func _code(ending: String, salt: int) -> String:
	return CompletionCode.encode(ending, 3, 0, "en", false, salt)


## The record itself: kept, read back after a restart, replaced, cleared.
func _service(a) -> void:
	var path := "user://test_completion_kept_%d.json" % Time.get_ticks_usec()
	var p = ProgressService.new(path)
	a.is_true(p.has_method("completion_code") and p.has_method("record_completion_code"),
		"ProgressService answers completion_code() and record_completion_code()")
	if not (p.has_method("completion_code") and p.has_method("record_completion_code")):
		return
	a.equals(String(p.completion_code()), "", "nothing kept before a run has ended")
	var first := _code("redirect", 1234)
	p.record_completion_code(first)
	a.equals(String(p.completion_code()), first, "the code is kept")
	var again = ProgressService.new(path)
	again.load_progress()
	a.equals(String(again.completion_code()), first, "...and read back after a restart")
	var second := _code("record", 77)
	again.record_completion_code(second)
	a.equals(String(again.completion_code()), second, "a later finished run's code replaces it")
	var third = ProgressService.new(path)
	third.load_progress()
	a.equals(String(third.completion_code()), second, "...on disk too")
	third.record_completion_code("not a code")
	a.equals(String(third.completion_code()), second, "garbage is not kept over a real code")
	third.record_completion_code("")
	a.equals(String(third.completion_code()), second, "an empty code does not wipe it")
	# The rest of the record is untouched by it.
	third.record_milestone(ProgressService.ENDING)
	third.record_ending("record", [{"chapter_id": "a"}])
	var fourth = ProgressService.new(path)
	fourth.load_progress()
	a.equals([int(fourth.furthest_milestone()), fourth.endings_seen(), String(fourth.completion_code())],
		[ProgressService.ENDING, ["record"], second], "milestone, endings and the code all come back")
	fourth.clear()
	a.equals(String(fourth.completion_code()), "", "clearing progress clears the code")
	var fifth = ProgressService.new(path)
	fifth.load_progress()
	a.equals(String(fifth.completion_code()), "", "...on disk too")
	fifth.clear()


## progress.json as builds 66-74 wrote it (no such field), and garbage in it.
func _old_files(a) -> void:
	var path := "user://test_completion_old_%d.json" % Time.get_ticks_usec()
	var cases := {
		"build 74, mid run (CA3 fixture)": "{\"endings_seen\":[],\"furthest\":5,\"last_run_pillars\":[]}",
		"build 74, after an ending": "{\"endings_seen\":[\"redirect\"],\"furthest\":7,\"last_run_pillars\":[{\"chapter_id\":\"a\",\"is_canonical\":true}],\"code_salt\":321}",
		"a number": "{\"endings_seen\":[],\"furthest\":7,\"completion_code\":12}",
		"short": "{\"endings_seen\":[],\"furthest\":7,\"completion_code\":\"FRG-1234\"}",
		"bad check": "{\"endings_seen\":[],\"furthest\":7,\"completion_code\":\"FRG-0000-0000\"}",
		"an FP1 code": "{\"endings_seen\":[],\"furthest\":7,\"completion_code\":\"%s\"}" % CompletionCode.encode_progress(7, 2, "en", false, 5),
	}
	for name in cases:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(String(cases[name]))
		file.close()
		var p = ProgressService.new(path)
		var loaded: Dictionary = p.load_progress()
		a.equals(loaded.get("ok"), true, "%s: progress.json loads" % name)
		if p.has_method("completion_code"):
			a.equals(String(p.completion_code()), "", "%s: no completion code shown" % name)
		if name == "build 74, after an ending":
			a.equals([p.endings_seen(), int(p.furthest_milestone()), int(p.code_salt())], [["redirect"], 7, 321],
				"%s: the rest reads as before" % name)
	var good := _code("redirect", 9)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{\"endings_seen\":[\"redirect\"],\"furthest\":7,\"completion_code\":\"%s\"}" % good)
	file.close()
	var p2 = ProgressService.new(path)
	p2.load_progress()
	if p2.has_method("completion_code"):
		a.equals(String(p2.completion_code()), good, "a real FRG code in the file is read")
	p2.clear()


func _open_settings(main) -> Array:
	main._open_settings_from_title()
	var menu = main.pause_menu
	var got := [String(menu.progress_code), String(menu.get("completion_code")) if "completion_code" in menu else "<none>"]
	menu.close()
	main._set_paused(false)
	return got


## The whole way: a real run to its decision, the code kept as it resolves,
## the last card showing that code, a restart, SETTINGS and the pause menu.
func _the_run(a) -> void:
	var flow = EndingFlow.new()
	var root := "user://saves_test_completion_kept_%d" % Time.get_ticks_usec()
	var main = flow._boot(a, root)
	if main == null:
		return
	a.is_true(main.has_method("stored_completion_code"), "Main answers stored_completion_code()")
	a.is_true("completion_code" in main.pause_menu, "the pause menu takes a completion_code")
	if not main.has_method("stored_completion_code") or not ("completion_code" in main.pause_menu):
		flow._cleanup(main)
		return
	a.equals(String(main.stored_completion_code()), "", "a fresh player has no completion code")
	a.equals(_open_settings(main)[1], "", "...and SETTINGS shows none")
	flow._reach_the_end(main, true)
	flow._dismiss_until_choice(main)
	a.equals(String(main.stored_completion_code()), "", "...nor while the decision is still open")
	main.final_choice.index = flow._index_of_open(main.final_choice.choices)
	main.final_choice._unhandled_input(flow._accept())
	var kept := String(main.progress.completion_code())
	a.is_true(RegEx.create_from_string("^" + FRG + "$").search(kept) != null,
		"the code is kept the moment the run resolves, before the ending cards (%s)" % kept)
	a.is_true(bool(CompletionCode.decode(kept).get("ok", false)), "...and it is a real FRG code")
	a.is_true(flow._dismiss_until_restart(main), "the run reaches its last card")
	var body := String(main.dialogue.body_label.text)
	var shown := RegEx.create_from_string(FRG).search(body)
	a.is_true(shown != null and shown.get_string() == kept, "the last card shows the kept code (%s)" % body.replace("\n", " / "))
	a.equals(String(main.stored_completion_code()), kept, "Main reads the kept code")
	flow._shutdown(main)

	# A reload: a new Main on the same files.
	var next = flow._boot(a, root)
	if next == null:
		return
	a.equals(String(next.stored_completion_code()), kept, "after a reload the same code is still there")
	var look1: Array = _open_settings(next)
	var look2: Array = _open_settings(next)
	a.equals(look1[1], kept, "the title's SETTINGS shows the same code")
	a.equals(look2[1], look1[1], "a second look gives the identical string")
	a.is_true(String(look1[0]).begins_with("FP1-"), "the progress code is still shown beside it")
	SettingsService.portal_forced = 1
	a.equals(String(next.stored_completion_code()), "", "portal build: no completion code")
	a.equals(_open_settings(next)[1], "", "portal build: SETTINGS shows none")
	SettingsService.portal_forced = 0
	# In play, the pause menu.
	next._dismiss_title()
	RoundTrip.new()._read_every_line(next)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	next._unhandled_input(esc)
	a.is_true(next.pause_menu.visible, "ESC pauses")
	a.equals(String(next.pause_menu.completion_code), kept, "the pause menu shows the kept code too")
	next.pause_menu.close()
	next._set_paused(false)
	# A later finished run replaces it with its own.
	next._dialogue_queue.clear()
	next.dialogue.dismiss()
	next._ending = {"id": "redirect", "ok": true, "title": "T", "cards": []}
	next._completion_code = ""
	next._present_ending_close()
	var later := RegEx.create_from_string(FRG).search(String(next.dialogue.body_label.text))
	a.is_true(later != null, "the later run's card shows a code")
	if later != null:
		a.equals(String(next.stored_completion_code()), later.get_string(), "the later run's code replaces the old one")
	next.dialogue.dismiss()
	next.progress.clear()
	a.equals(String(next.stored_completion_code()), "", "cleared progress: no code")
	a.equals(_open_settings(next)[1], "", "...and SETTINGS shows none")
	flow._cleanup(next)


## Drawn beside the progress code in every language, text size and both
## openings: inside the band, clear of the title's words, the progress code
## and the hint; the hint then reads the last card's line.
func _layout(a) -> void:
	var rt = RoundTrip.new()
	var main = rt._boot(a, "user://saves_test_completion_layout_%d" % Time.get_ticks_usec())
	if main == null:
		return
	var menu = main.pause_menu
	if not ("completion_code" in menu) or not menu.has_method("completion_rects") or not menu.has_method("progress_hint"):
		a.is_true(false, "the pause menu answers completion_rects() and progress_hint()")
		rt._cleanup(main)
		return
	main._open_settings_from_title()
	a.equals(menu.completion_rects().size(), 0, "no completion code: nothing more is drawn")
	a.equals(String(menu.progress_hint()), TranslationServer.translate(PROGRESS_HINT), "no completion code: the hint is the progress hint")
	menu.close()
	main._set_paused(false)
	var title: Label = menu.get_node("Root/Title")
	for title_mode in [true, false]:
		menu.open(title_mode)
		menu.progress_code = "FP1-WWWW-WWWW"
		menu.completion_code = "FRG-WWWW-WWWW"
		for loc in LOCALES:
			TranslationServer.set_locale(loc)
			for step in SettingsService.TEXT_SCALES:
				main.settings.set_text_scale(float(step))
				if menu.has_method("_reword"):
					menu._reword()
				menu._refresh()
				var at := "%s, %s, text %d%%" % ["SETTINGS" if title_mode else "paused", loc, roundi(float(step) * 100.0)]
				var rects: Array = menu.progress_rects()
				var extra: Array = menu.completion_rects()
				a.equals([rects.size(), extra.size()], [2, 1], "%s: progress code, hint and completion code drawn" % at)
				if rects.size() != 2 or extra.size() != 1:
					continue
				a.equals(String(menu.progress_hint()), TranslationServer.translate(NEW_HINT), "%s: the hint is the last card's line" % at)
				var font := title.get_theme_font("font")
				var w := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
				var origin := title.position + (title.get_parent() as Control).position
				var words := Rect2(origin.x + (title.size.x - w) * 0.5, origin.y, w, title.size.y)
				var all: Array = [rects[0], rects[1], extra[0]]
				for r in all:
					a.is_true(BAND.encloses(r), "%s: %s inside %s" % [at, str(r), str(BAND)])
					a.is_true(not (r as Rect2).intersects(words), "%s: %s clears the title's words %s" % [at, str(r), str(words)])
					a.is_true((r as Rect2).size.y >= 8.0, "%s: %s is a readable line" % [at, str(r)])
				for i in all.size():
					for j in range(i + 1, all.size()):
						a.is_true(not (all[i] as Rect2).intersects(all[j]), "%s: %s and %s do not overlap" % [at, str(all[i]), str(all[j])])
		menu.close()
		main._set_paused(false)
	main.settings.set_text_scale(1.0)
	TranslationServer.set_locale("en")
	menu.completion_code = ""
	rt._cleanup(main)
