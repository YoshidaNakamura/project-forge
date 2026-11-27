extends RefCounted

## Reproduction of batch 62's SUSPECTED BUG (Cursor, 26/11), written by Claude
## (Game Lab) from Cursor's sketch: on the demo end card, pad B is heard by
## the dialogue panel before Main. Does B still reach the title?
## The panel is a child of Main, so Godot gives it _unhandled_input first;
## Main only hears the press if the panel did not mark it handled.

const Confirm := preload("res://tests/test_new_game_confirm.gd")
const Demo := preload("res://tests/test_demo_shift1.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")


func run(a) -> void:
	var c = Confirm.new()
	c._d = Demo.new()
	c._d._S = load("res://scripts/app/settings_service.gd")
	c._d._read_chapter_ids(a)
	c._d._pin(1)
	for warned in [false, true]:
		var tag := "warned" if warned else "unwarned"
		var main = c._card(a, "padb_" + tag)
		if main == null:
			continue
		if warned:
			main._unhandled_input(c._d._key(KEY_R))
		# The card's read-hold is over.
		main.dialogue._whole_msec = Time.get_ticks_msec() - int(main.dialogue._dismiss_hold_ms) - 1
		var dismissed := [0]
		main.dialogue.dismissed.connect(func() -> void: dismissed[0] += 1)
		var pad_b = c._pad(JOY_BUTTON_B)
		main.dialogue._unhandled_input(pad_b)
		print("INFO [%s] panel dismissed on B: %d; held=%s ceremony=%s hold_ms=%d" % [tag, dismissed[0],
			str(main.dialogue.get("_held")), str(main.dialogue.get("_ceremony")), int(main.dialogue._dismiss_hold_ms)])
		if dismissed[0] == 0:
			main._unhandled_input(pad_b)
		a.equals(dismissed[0], 0, "[%s] the card does not take pad B for itself (no dismiss, no re-present)" % tag)
		a.is_true(not main._demo_end_up or bool(main.get("_returning_to_title")),
			"[%s] pad B on the demo end card, heard by the card first, leaves for the title" % tag)
		a.is_true(c._kept(main), "[%s] ...and the code is kept" % tag)
		c._d._cleanup(main)
	_veil(a, c)
	c._d._pin(-1)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")


## Round 2 (Game Lab 2's review, N1): while the cover is still stepping in
## (0.375 s in the live game) the card has not been seen. Pad B then keeps
## its old job - the cover ends and the card is whole - and does NOT leave
## for the title. The harness is off the tree, so _step_in_veil never runs;
## the state it leaves is set by hand, as in Game Lab 2's probe.
func _veil(a, c) -> void:
	var main = c._card(a, "padb_veil")
	if main == null:
		return
	var d = main.dialogue
	d._veiling = true
	d._revealing = false
	d._show_card(false)
	d.body_label.visible_characters = 0
	var dismissed := [0]
	d.dismissed.connect(func() -> void: dismissed[0] += 1)
	var pad_b = c._pad(JOY_BUTTON_B)
	d._unhandled_input(pad_b)
	var panel_took: bool = (not d._veiling) or dismissed[0] > 0
	if not panel_took:
		main._unhandled_input(pad_b)
	a.is_true(not bool(main.get("_returning_to_title")) and main._demo_end_up,
		"[veil] pad B while the cover steps in does not leave the card before it is seen")
	a.is_true(not d._veiling, "[veil] ...it ends the cover, as ENTER and ESC do")
	a.equals(dismissed[0], 0, "[veil] ...and does not dismiss the card")
	a.is_true(c._kept(main), "[veil] ...and the code is kept")
	# The next B, the card now whole, goes to the title.
	d._finish_reveal()
	d._whole_msec = Time.get_ticks_msec() - int(d._dismiss_hold_ms) - 1
	d._unhandled_input(pad_b)
	if dismissed[0] == 0:
		main._unhandled_input(pad_b)
	a.is_true(not main._demo_end_up or bool(main.get("_returning_to_title")),
		"[veil] the next pad B, the card whole, leaves for the title")
	c._d._cleanup(main)
