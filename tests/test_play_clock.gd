extends RefCounted

## The opening key strip and the FIRST STEP line last for time played, not for
## time on the wall clock (backlog 23; seen on the web build 84, 18/11: ESC two
## seconds after the briefing, 35 seconds in the pause menu, and the strip was
## gone on the way back).
##
## The brief: Main.clock_frame(now_msec, paused) is the play clock's one entry,
## called once a frame, also while the tree is paused. The time since the
## call before is "away" when the tree is paused or when it is more than 250 ms
## (no frame was drawn: a hidden tab). Away time moves forward the strip's
## deadline (hud.controls_until_msec) and the FIRST STEP line's
## (_first_step_hint_until) when that deadline was still running as the away
## time began. Time played moves nothing, and what has ended does not return.
##
## Every timeline here starts at the real clock and runs forward from it, as
## the game's does: the ticks clock is never negative, and a test process is
## only a second or two old.

const Hint := preload("res://tests/test_first_step_hint.gd")


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		a.is_true(false, "SceneTree required")
		return
	var h = Hint.new()
	var main = h._shift_one(a, "clock_probe")
	if main == null:
		return
	var has := bool(main.has_method("clock_frame"))
	a.is_true(has, "Main has the play clock's entry, clock_frame(now_msec, paused)")
	h._cleanup(main)
	if not has:
		return
	_test_the_strip_waits_out_a_pause(a, h)
	_test_the_strip_waits_out_frames_not_drawn(a, h)
	_test_time_played_counts(a, h)
	_test_what_has_ended_does_not_return(a, h)
	_test_the_first_step_line_waits_out_a_pause(a, h)
	_test_the_first_step_line_still_ends_in_play(a, h)
	_test_a_clock_that_does_not_move_forward_changes_nothing(a, h)
	_test_the_game_feeds_the_clock_while_paused(a, h)


# The wiring (review, lo44): the node that runs while the tree is paused gives
# the clock the real time and the tree's pause, frame by frame. The headless
# runner's nodes are not inside the tree yet, so the call is read in the source,
# as test_first_step_after_strip reads _offer_controls; the web run of the
# build is what shows it live.
func _test_the_game_feeds_the_clock_while_paused(a, h) -> void:
	var main = h._shift_one(a, "wiring")
	if main == null:
		return
	var keys: Node = main.get_node_or_null("DisplayKeys")
	a.is_true(keys != null and keys.process_mode == Node.PROCESS_MODE_ALWAYS,
		"Main keeps a child that runs while the tree is paused")
	a.is_true(keys != null and keys.get("main") == main, "...and it knows Main")
	var source := String((main.get_script() as Script).source_code)
	var at := source.find("class DisplayKeys extends Node:")
	var body := source.substr(at, source.find("\n\n\n", at) - at) if at >= 0 else ""
	a.is_true(body.contains("func _process("), "That child has a _process")
	a.is_true(body.contains("clock_frame(Time.get_ticks_msec(), get_tree().paused)"),
		"...which gives the clock the real time and the tree's pause")
	h._cleanup(main)


# The case seen on build 84: two seconds of strip, 35 seconds of pause menu.
func _test_the_strip_waits_out_a_pause(a, h) -> void:
	var main = h._shift_one(a, "pause")
	if main == null:
		return
	var hud = main.hud
	var esc := Time.get_ticks_msec()  # the last frame of play before ESC
	main.clock_frame(esc, false)
	hud.controls_until_msec = esc + 23000  # 2 s shown, 23 s left
	# The pause menu is up: frames go on, the tree is paused.
	main.clock_frame(esc + 16, true)
	main.clock_frame(esc + 12000, true)
	main.clock_frame(esc + 12016, true)
	main.clock_frame(esc + 35016, true)
	# Back in the room: this frame is play again.
	var back := esc + 35032
	main.clock_frame(back, false)
	a.equals(int(hud.controls_until_msec) - back, 23000 - 16,
		"After 35 s in the pause menu the strip still has its 23 s, less the one frame of play")
	a.is_true(float(hud.controls_alpha()) >= 1.0, "...and is fully shown")
	# From here it runs down in play as before.
	var t := back
	for _i in 10:
		t += 16
		main.clock_frame(t, false)
	a.equals(int(hud.controls_until_msec) - back, 23000 - 16, "Play after the pause moves its end no further")
	h._cleanup(main)


# A hidden tab: no frame for 40 seconds, the tree not paused.
func _test_the_strip_waits_out_frames_not_drawn(a, h) -> void:
	var main = h._shift_one(a, "gap")
	if main == null:
		return
	var hud = main.hud
	var left_at := Time.get_ticks_msec()
	main.clock_frame(left_at, false)
	hud.controls_until_msec = left_at + 23000
	var back := left_at + 40000
	main.clock_frame(back, false)
	a.equals(int(hud.controls_until_msec) - back, 23000,
		"After 40 s with no frame drawn the strip still has its 23 s")

	# The 8 seconds a click in the room shows are the same strip.
	main.clock_frame(back + 16, false)
	hud.controls_until_msec = back + 16 + 6000
	main.clock_frame(back + 32, false)
	main.clock_frame(back + 5032, true)
	a.equals(int(hud.controls_until_msec) - (back + 5032), 6000 - 16,
		"A click's strip waits out 5 s of pause too")
	h._cleanup(main)


func _test_time_played_counts(a, h) -> void:
	var main = h._shift_one(a, "play")
	if main == null:
		return
	var hud = main.hud
	var t := Time.get_ticks_msec()
	main.clock_frame(t, false)
	var until := t + 10000
	hud.controls_until_msec = until
	main._first_step_hint_until = until
	# Sixty frames a second, then a slow one, then the longest that is still play.
	for _i in 30:
		t += 16
		main.clock_frame(t, false)
	t += 120
	main.clock_frame(t, false)
	t += 250
	main.clock_frame(t, false)
	a.equals(int(hud.controls_until_msec), until, "Frames of play (16, 120, 250 ms apart) do not move the strip's end")
	a.equals(int(main._first_step_hint_until), until, "...nor the FIRST STEP line's")
	# One ms more than the gap is away time.
	main.clock_frame(t + 251, false)
	a.equals(int(hud.controls_until_msec), until + 251, "A 251 ms gap moves the strip's end by 251 ms")
	a.equals(int(main._first_step_hint_until), until + 251, "...and the FIRST STEP line's")
	h._cleanup(main)


func _test_what_has_ended_does_not_return(a, h) -> void:
	var main = h._shift_one(a, "ended")
	if main == null:
		return
	var hud = main.hud
	var before := Time.get_ticks_msec()
	main.clock_frame(before, false)
	hud.controls_until_msec = before - 1  # ended a moment before the tab was hidden
	main._first_step_hint_until = before - 1
	main.clock_frame(before + 40000, false)
	a.equals(int(hud.controls_until_msec), before - 1, "A strip that had ended before the gap is left as it was")
	a.equals(float(hud.controls_alpha()), 0.0, "...and is not shown")
	a.equals(int(main._first_step_hint_until), before - 1, "A FIRST STEP line that had ended is left as it was")

	# Ended exactly at the frame the away time began: not running, so not moved.
	hud.controls_until_msec = before + 40000
	main._first_step_hint_until = before + 40000
	main.clock_frame(before + 70000, true)
	a.equals(int(hud.controls_until_msec), before + 40000, "A strip whose end is the last frame itself has ended")
	a.equals(int(main._first_step_hint_until), before + 40000, "...and so has such a FIRST STEP line")

	hud.controls_until_msec = 0
	main._first_step_hint_until = 0
	main.clock_frame(before + 70016, true)
	main.clock_frame(before + 100000, true)
	a.equals(int(hud.controls_until_msec), 0, "No strip (0) stays no strip through a pause")
	a.equals(int(main._first_step_hint_until), 0, "No FIRST STEP line (0) stays none")
	a.equals(float(hud.controls_alpha()), 0.0, "Nothing is shown")
	h._cleanup(main)


func _test_the_first_step_line_waits_out_a_pause(a, h) -> void:
	var main = h._shift_one(a, "line_pause")
	if main == null:
		return
	main.hud.controls_until_msec = 0
	main._maybe_first_step_hint()
	var seal := String(main._anchor_name("seal_c17"))
	a.is_true(not seal.is_empty() and String(main.hud.target_hint.text).contains(seal),
		"The FIRST STEP line is up ('%s')" % String(main.hud.target_hint.text))
	var esc := Time.get_ticks_msec()
	main.clock_frame(esc, false)
	main._first_step_hint_until = esc + 4000  # 2 s read, 4 s left
	main.clock_frame(esc + 16, true)
	main.clock_frame(esc + 20016, true)
	var back := esc + 20032
	main.clock_frame(back, false)
	a.equals(int(main._first_step_hint_until) - back, 4000 - 16,
		"After 20 s in the pause menu the line still has its 4 s, less the one frame of play")
	main._refresh_target_prompt()
	a.is_true(String(main.hud.target_hint.text).contains(seal),
		"...and is still on the HUD ('%s')" % String(main.hud.target_hint.text))
	h._cleanup(main)


func _test_the_first_step_line_still_ends_in_play(a, h) -> void:
	var main = h._shift_one(a, "line_play")
	if main == null:
		return
	main.hud.controls_until_msec = 0
	main._maybe_first_step_hint()
	var start := Time.get_ticks_msec()
	main.clock_frame(start, false)
	var until := start + 6000
	main._first_step_hint_until = until
	var t := start
	while t < start + 7000:
		t += 100
		main.clock_frame(t, false)
	a.equals(int(main._first_step_hint_until), until, "Seven seconds of play leave the six-second line's end where it was")
	# The wall clock reaching that end takes the line down, as before.
	main._first_step_hint_until = Time.get_ticks_msec() - 1
	main._refresh_target_prompt()
	a.equals(String(main.hud.target_hint.text), "", "...and once it is reached the line goes")
	h._cleanup(main)


func _test_a_clock_that_does_not_move_forward_changes_nothing(a, h) -> void:
	var main = h._shift_one(a, "back")
	if main == null:
		return
	var hud = main.hud
	var now := Time.get_ticks_msec()
	main.clock_frame(now + 30000, false)
	var until := now + 60000
	hud.controls_until_msec = until
	main.clock_frame(now + 30000, true)
	main.clock_frame(now, true)
	a.equals(int(hud.controls_until_msec), until, "The same time again, or an earlier one, moves nothing")
	# The earlier time was recorded: from it, 30 s of pause is 30 s away.
	main.clock_frame(now + 30000, true)
	a.equals(int(hud.controls_until_msec), until + 30000, "...and the clock goes on from the time last given")
	h._cleanup(main)
