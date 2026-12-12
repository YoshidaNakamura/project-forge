extends RefCounted

## Two more anonymous pings (13/12/2026). GoatCounter 11-13/12: the one stranger
## session reached m3 "board-opened" and never m4 "shift1-filed"; nothing is
## counted in between, so nobody can say where that player stopped. m11
## "first-pin" = the first time a card is really pinned on the case board;
## m12 "report-opened" = the first time the report opens. Same rules as every
## other ping (once per page load, web demo only, empty SITE = off, no id).
## Tests written by Claude (System Asus) before the code; the implementer must
## not edit this file.

const MilestonePing := preload("res://scripts/app/milestone_ping.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const ShiftOneHelper := preload("res://tests/test_shift_one_code.gd")

var _sent: Array = []


func run(a) -> void:
	_names(a)
	_wiring(a)
	_report_behaviour(a)
	_restore()


func _sender(url: String) -> void:
	_sent.append(url)


func _setup() -> void:
	_sent.clear()
	MilestonePing.reset_for_test()
	MilestonePing.site_for_test = "gsmforge"
	MilestonePing.web_forced = 1
	MilestonePing.sender = Callable(self, "_sender")
	SettingsService.demo_forced = 1


func _restore() -> void:
	MilestonePing.reset_for_test()
	MilestonePing.site_for_test = null
	MilestonePing.web_forced = -1
	MilestonePing.sender = Callable()
	SettingsService.demo_forced = -1


func _count(part: String) -> int:
	return _sent.filter(func(u): return String(u).contains(part)).size()


func _names(a) -> void:
	var c: Dictionary = (load("res://scripts/app/milestone_ping.gd") as Script).get_script_constant_map()
	a.equals(int(c.get("FIRST_PIN", -1)), 11, "MilestonePing.FIRST_PIN is 11")
	a.equals(int(c.get("REPORT_OPENED", -1)), 12, "MilestonePing.REPORT_OPENED is 12")
	_setup()
	a.is_true(MilestonePing.url_for(11).contains("m11-first-pin"), "m11 path: " + MilestonePing.url_for(11))
	a.is_true(MilestonePing.url_for(12).contains("m12-report-opened"), "m12 path: " + MilestonePing.url_for(12))
	a.is_true(MilestonePing.note(11), "First first-pin is sent")
	a.is_true(not MilestonePing.note(11), "Second first-pin in the same page load is not")
	MilestonePing.site_for_test = ""
	MilestonePing.reset_for_test()
	_sent.clear()
	a.is_true(not MilestonePing.note(12), "Empty SITE: report-opened sends nothing")
	a.equals(_sent.size(), 0, "Empty SITE: sender never called")
	# The progress milestones keep their numbers and names.
	_setup()
	a.is_true(MilestonePing.url_for(3).contains("m3-board-opened"), "m3 unchanged")
	a.is_true(MilestonePing.url_for(4).contains("m4-shift1-filed"), "m4 unchanged")


func _wiring(a) -> void:
	var main_src: String = FileAccess.get_file_as_string("res://scripts/app/main.gd")
	var board_src: String = FileAccess.get_file_as_string("res://scripts/ui/case_board.gd")
	a.is_true(main_src.contains("MilestonePing.FIRST_PIN") or board_src.contains("MilestonePing.FIRST_PIN"),
		"main.gd or case_board.gd sends FIRST_PIN")
	a.is_true(main_src.contains("MilestonePing.REPORT_OPENED"), "main.gd sends REPORT_OPENED")
	# A refused pin is not a pin: the ping may not sit on the refusal path.
	var refuse := board_src.find("pin_refused.emit()")
	var ping := board_src.find("MilestonePing.FIRST_PIN")
	if ping >= 0 and refuse >= 0:
		var fn_start := board_src.rfind("\nfunc ", ping)
		a.is_true(not (ping > fn_start and ping < refuse and board_src.rfind("\nfunc ", refuse) == fn_start),
			"FIRST_PIN is not sent before the slot has accepted the card")


## The real main: opening the report pings m12 once per page load; a report
## that does not open (dialogue up) pings nothing.
func _report_behaviour(a) -> void:
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_milestone_board_%d" % Time.get_ticks_usec())
	if main == null:
		return
	a.is_true(main.report_ui != null, "Main has a report")
	if main.report_ui == null:
		helper._cleanup(main)
		return
	_setup()
	if main.dialogue != null:
		main.dialogue.visible = true
		main._open_report()
		a.equals(_count("report-opened"), 0, "Dialogue up, report does not open: no report-opened ping")
		main.dialogue.visible = false
	main._open_report()
	a.equals(_count("m12-report-opened"), 1, "Report opened: exactly one m12-report-opened ping")
	main._open_report()
	a.equals(_count("m12-report-opened"), 1, "Opened again in the same page load: still one")
	_setup()
	MilestonePing.site_for_test = ""
	main._open_report()
	a.equals(_sent.size(), 0, "Real main with SITE empty: opening the report sends nothing")
	helper._cleanup(main)
