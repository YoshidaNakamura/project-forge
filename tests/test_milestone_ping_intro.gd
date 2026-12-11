extends RefCounted

## Two more anonymous pings (Grok G-IN1, 11/12/2026): CP-FUN1 found ~55-60 s of
## intro text before a new web player can move. To measure that instead of
## guessing: m9 "intro-skipped" when the player skips the intro (ESC), m10
## "first-move" the first time the player character actually moves. Same rules
## as the other pings (once per page load, web demo only, empty SITE = off).
## Tests written by Claude (System Asus) before the code; the implementer must
## not edit this file.

const MilestonePing := preload("res://scripts/app/milestone_ping.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const ShiftOneHelper := preload("res://tests/test_shift_one_code.gd")

var _sent: Array = []


func run(a) -> void:
	_names(a)
	_wiring(a)
	_intro_behaviour(a)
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


func _names(a) -> void:
	var c: Dictionary = (load("res://scripts/app/milestone_ping.gd") as Script).get_script_constant_map()
	a.equals(int(c.get("INTRO_SKIPPED", -1)), 9, "MilestonePing.INTRO_SKIPPED is 9")
	a.equals(int(c.get("FIRST_MOVE", -1)), 10, "MilestonePing.FIRST_MOVE is 10")
	_setup()
	a.is_true(MilestonePing.url_for(9).contains("m9-intro-skipped"), "m9 path: " + MilestonePing.url_for(9))
	a.is_true(MilestonePing.url_for(10).contains("m10-first-move"), "m10 path: " + MilestonePing.url_for(10))
	a.is_true(MilestonePing.note(10), "First first-move is sent")
	a.is_true(not MilestonePing.note(10), "Second first-move in the same page load is not")
	MilestonePing.site_for_test = null
	MilestonePing.reset_for_test()
	_sent.clear()
	a.is_true(not MilestonePing.note(9), "Empty SITE: intro-skipped sends nothing")
	a.equals(_sent.size(), 0, "Empty SITE: sender never called")


func _wiring(a) -> void:
	var main_src: String = FileAccess.get_file_as_string("res://scripts/app/main.gd")
	var player_src: String = FileAccess.get_file_as_string("res://scripts/world/player_controller.gd")
	if player_src.is_empty():
		for p in ["res://scripts/app/player_controller.gd", "res://scripts/player/player_controller.gd", "res://scripts/ui/player_controller.gd"]:
			if player_src.is_empty():
				player_src = FileAccess.get_file_as_string(p)
	a.is_true(main_src.contains("MilestonePing.INTRO_SKIPPED"), "main.gd sends INTRO_SKIPPED")
	a.is_true(main_src.contains("MilestonePing.FIRST_MOVE") or player_src.contains("FIRST_MOVE"), "main.gd or the player controller sends FIRST_MOVE")


## Run the real main: a skipped intro pings m9 once; an intro that runs out
## (advance past the last frame) does not.
func _intro_behaviour(a) -> void:
	var helper = ShiftOneHelper.new()
	var main = helper._boot(a, "user://saves_test_milestone_intro_%d" % Time.get_ticks_usec())
	if main == null:
		return
	_setup()
	main._start_intro(false)
	a.is_true(main.intro != null, "Intro is up")
	var guard := 0
	while main.intro != null and is_instance_valid(main.intro) and not main.intro.is_over() and guard < 50:
		main.intro.advance()
		guard += 1
	a.is_true(not _sent.any(func(u): return String(u).contains("intro-skipped")), "Intro read to the end: no intro-skipped ping")
	_setup()
	main._start_intro(false)
	main.intro.skip()
	a.equals(_sent.filter(func(u): return String(u).contains("m9-intro-skipped")).size(), 1, "Intro skipped: exactly one m9-intro-skipped ping")
	_setup()
	MilestonePing.site_for_test = null
	main._start_intro(false)
	main.intro.skip()
	a.equals(_sent.size(), 0, "Real main with SITE empty: a skip sends nothing")
	# Copilot CP-MS3: WATCH INTRO from the title is a replay, not the first-run
	# intro; skipping it must not count as an intro skip.
	_setup()
	main._start_intro(true)
	main.intro.skip()
	a.is_true(not _sent.any(func(u): return String(u).contains("intro-skipped")), "Replay from the title skipped: no intro-skipped ping")
	_first_move_behaviour(a, main)
	helper._cleanup(main)


## Copilot CP-MS3: m10 had only a source check. Drive the real player's stride:
## standing still or creeping under the walk floor sends nothing; the first
## real step sends m10 once.
func _first_move_behaviour(a, main) -> void:
	a.is_true(main.player != null, "Main has a player")
	if main.player == null:
		return
	_setup()
	var p = main.player
	# The harness main is not in the scene tree: a footstep sound would raise an
	# engine error, so the step player is set aside while the stride runs.
	var steps: Node = p.get_node_or_null("StepPlayer")
	if steps != null:
		steps.name = "StepPlayerMutedForTest"
	p._stride(0.016, Vector2.ZERO, 0.0)
	p._stride(0.016, Vector2.RIGHT, p.speed * 0.1)
	a.is_true(not _sent.any(func(u): return String(u).contains("first-move")), "Standing or creeping under the walk floor: no first-move ping")
	p._stride(0.016, Vector2.RIGHT, p.speed)
	p._stride(0.016, Vector2.RIGHT, p.speed)
	a.equals(_sent.filter(func(u): return String(u).contains("m10-first-move")).size(), 1, "First real step: exactly one m10-first-move ping")
	if steps != null:
		steps.name = "StepPlayer"
