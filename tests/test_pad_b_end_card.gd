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
	c._d._pin(-1)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")
