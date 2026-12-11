extends RefCounted

## Anonymous milestone pings (Minh approved 11/12/2026 16:12: GoatCounter
## counts where web-demo players stop). Written by Claude (System Asus) before
## the code. One ping per milestone per page load, only on the web demo, never
## on a store build, never when no site code is set; the URL carries the
## milestone and nothing about the player.

const MilestonePing := preload("res://scripts/app/milestone_ping.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const ProgressService := preload("res://scripts/app/progress_service.gd")
const ShiftOneHelper := preload("res://tests/test_shift_one_code.gd")

var _sent: Array = []


func run(a) -> void:
	_off_by_default(a)
	_url_shape(a)
	_web_demo_sends_once(a)
	_not_outside_web_demo(a)
	_main_wiring(a)
	_restore()


func _sender(url: String) -> void:
	_sent.append(url)


func _setup(site: String, web: int, demo: int) -> void:
	_sent.clear()
	MilestonePing.reset_for_test()
	MilestonePing.site_for_test = site
	MilestonePing.web_forced = web
	MilestonePing.sender = Callable(self, "_sender")
	SettingsService.demo_forced = demo


func _restore() -> void:
	MilestonePing.reset_for_test()
	MilestonePing.site_for_test = null
	MilestonePing.web_forced = -1
	MilestonePing.sender = Callable()
	SettingsService.demo_forced = -1
	SettingsService.portal_forced = -1


func _off_by_default(a) -> void:
	var c: Dictionary = (load("res://scripts/app/milestone_ping.gd") as Script).get_script_constant_map()
	a.equals(String(c.get("SITE", "x")), "gsmstudio", "Site code Minh created 11/12 21:36 (gsmstudio.goatcounter.com); web demo only")
	_setup("", 1, 1)
	MilestonePing.site_for_test = ""
	a.is_true(not MilestonePing.enabled(), "Empty SITE: not enabled even on the web demo")
	a.is_true(not MilestonePing.note(ProgressService.BEGAN), "Empty SITE: note() sends nothing")
	a.equals(_sent.size(), 0, "Empty SITE: sender never called")


func _url_shape(a) -> void:
	_setup("gsmforge", 1, 1)
	var u: String = MilestonePing.url_for(ProgressService.BOARD_OPENED)
	a.is_true(u.begins_with("https://gsmforge.goatcounter.com/count?"), "Pixel endpoint of the site: " + u)
	a.is_true(u.contains("p=%2Fforge-demo%2Fm3-board-opened") or u.contains("p=/forge-demo/m3-board-opened"), "Path names the milestone: " + u)
	a.is_true(u.contains("e=true"), "Sent as an event, not a page view: " + u)
	for banned in ["FS1", "FRG", "FP1", "user", "id=", "uid", "minutes"]:
		a.is_true(not u.contains(banned), "URL carries nothing about the player (" + banned + "): " + u)
	a.equals(MilestonePing.url_for(99), "", "Unknown milestone: no URL")
	a.equals(MilestonePing.url_for(MilestonePing.FORM_OPENED).contains("form-opened"), true, "Form opened has its own path")


func _web_demo_sends_once(a) -> void:
	_setup("gsmforge", 1, 1)
	a.is_true(MilestonePing.enabled(), "Web demo with a site: enabled")
	a.is_true(MilestonePing.note(ProgressService.BEGAN), "First BEGAN is sent")
	a.is_true(not MilestonePing.note(ProgressService.BEGAN), "Second BEGAN in the same page load is not")
	MilestonePing.note(ProgressService.BOARD_OPENED)
	MilestonePing.note(ProgressService.FIRST_COMMIT)
	a.equals(_sent.size(), 3, "Three distinct milestones, three pings, in any order")
	a.is_true(String(_sent[2]).contains("m2-first-commit"), "A lower milestone after a higher one still counts")


func _not_outside_web_demo(a) -> void:
	_setup("gsmforge", 0, 1)
	a.is_true(not MilestonePing.note(ProgressService.BEGAN), "Desktop demo: no ping")
	_setup("gsmforge", 1, 0)
	a.is_true(not MilestonePing.note(ProgressService.BEGAN), "Web build that is not the demo: no ping")
	_setup("gsmforge", 1, 1)
	SettingsService.portal_forced = 1
	a.is_true(not MilestonePing.note(ProgressService.BEGAN), "Store build: no ping")
	SettingsService.portal_forced = -1
	a.equals(_sent.size(), 0, "None of those called the sender")


func _main_wiring(a) -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/app/main.gd")
	var rec: int = src.find("func _record_milestone(")
	a.is_true(rec >= 0, "main.gd has _record_milestone")
	var body: String = src.substr(rec, 400)
	a.is_true(body.contains("MilestonePing.note("), "_record_milestone pings every milestone it records")
	var op: int = src.find("func _open_form(")
	a.is_true(op >= 0 and src.substr(op, 400).contains("MilestonePing.note(MilestonePing.FORM_OPENED)"), "_open_form pings when a tab opens")
	_main_behaviour(a)


var _answer := true
var _opened: Array = []


func _opener(url: String) -> bool:
	_opened.append(url)
	return _answer


## Copilot CP-MS2: run the real main, not only read its source.
func _main_behaviour(a) -> void:
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_milestone_ping_%d" % Time.get_ticks_usec())
	if main == null:
		return
	main.form_opener = Callable(self, "_opener")
	_setup("gsmforge", 1, 1)
	_opened.clear()
	a.equals(main._open_form(""), false, "Empty URL: _open_form still says no")
	a.equals(_opened.size(), 0, "...without calling the opener")
	_answer = false
	a.equals(main._open_form("https://example.test/f"), false, "Opener says no: _open_form says no")
	a.is_true(not _sent.any(func(u): return String(u).contains("form-opened")), "...and no form-opened ping")
	_answer = true
	a.equals(main._open_form("https://example.test/f"), true, "Opener says yes: _open_form says yes")
	a.equals(_sent.filter(func(u): return String(u).contains("form-opened")).size(), 1, "...and exactly one form-opened ping")
	main._open_form("https://example.test/f")
	a.equals(_sent.filter(func(u): return String(u).contains("form-opened")).size(), 1, "A second open in the same page load: no second ping")
	main._record_milestone(ProgressService.BOARD_OPENED)
	a.is_true(_sent.any(func(u): return String(u).contains("m3-board-opened")), "_record_milestone sends the milestone's ping")
	_setup("", 1, 1)
	MilestonePing.site_for_test = ""
	_answer = true
	main._record_milestone(ProgressService.SHIFT1_FILED)
	main._open_form("https://example.test/f")
	a.equals(_sent.size(), 0, "Real main with SITE empty: nothing sent")
	helper._cleanup(main)
