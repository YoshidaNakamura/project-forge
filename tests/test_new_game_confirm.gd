extends RefCounted

## Batch 57 (written by Claude, Game Lab, from the spec before Cursor's run):
## on the shift-one demo's end card, R (or the pad's BACK) no longer erases the
## run on the first press. The first press only turns the card's key row into
## a warning; a second press erases the run and its kept FS1 code as before.
## The FS1 code is the only way the studio counts strangers who finish the
## demo, so one stray press must not lose it (System HP 26/11 08:42).
##
## Spec:
## - main.NEW_GAME_CONFIRM_KEYS == "R again erases this run; the code stays" (# i18n)
##   (was "...and its code" until the FS1 code was kept through a new game,
##   batch 79: the pause menu and SETTINGS still show it, so the old words
##   overstated)
## - first R / BACK on the demo card: save, kept code and replay request are
##   untouched; dialogue.ceremony_keys becomes tr(NEW_GAME_CONFIRM_KEYS); the
##   O form pair is still on the row
## - second R / BACK (either device) while warned: the old restart
## - an echo R is not a second press
## - the card shown again (ENTER/ESC, CONTINUE) starts unwarned: the row says
##   tr(NEW_GAME_KEYS) again and one R erases nothing
## - B to the title still works while warned, and erases nothing
## - the warning is in ui.pot and translated in the eight .po files, starting
##   with the key "R", and the warned row fits the card's 600 px key row
## Round 2 (Game Lab 2's review F1-F3):
## - the first press sounds res://assets/audio/ui_arm.wav (UiMotion.cue) and the
##   warned row is drawn in UiPalette.DANGER: dialogue.ceremony_warning is true and
##   dialogue.ceremony_ink() is DANGER; unwarned, false and UiPalette.DIM
## - R / BACK while the card's key row is still hidden (words typing out or the
##   veil) does nothing: dialogue.ceremony_keys_shown() is false then
## - de and ja say the warning in the files' own words for a run's record

const Demo := preload("res://tests/test_demo_shift1.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const FS1 := Demo.FS1
const LANGS := Demo.LANGS
const CONFIRM_EN := "R again erases this run; the code stays"
const UiPalette := preload("res://scripts/ui/ui_palette.gd")
const ARM_CUE := "res://assets/audio/ui_arm.wav"
const EXACT := {
	"de": "R erneut löscht Spielstand, Code bleibt",
	"es": "R otra vez borra partida, el código queda",
	"fr": "R encore efface partie, le code reste",
	"ja": "R 再押しで今回の記録を消去・コードは残る",
	"pt_BR": "R de novo apaga jogo, o código fica",
	"ru": "R снова стирает игру, код остаётся",
	"vi": "R lần nữa xoá ván, mã vẫn còn",
	"zh_CN": "R 再按清除本局，第一班码保留",
}

var _d = null


func run(a) -> void:
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._read_chapter_ids(a)
	_d._pin(1)
	InputGlyphs.pad = false
	_constant(a)
	_keyboard_two_presses(a)
	_pad_two_presses(a)
	_echo_is_not_a_press(a)
	_card_again_is_unwarned(a)
	_title_while_warned(a)
	_signal_of_the_warning(a)
	_hidden_row_takes_no_r(a)
	_text(a)
	_row_fits(a)
	InputGlyphs.pad = false
	_d._pin(-1)
	TranslationServer.set_locale("en")


func _constant(a) -> void:
	var main = _card(a, "const")
	if main == null:
		return
	a.equals(String(main.get("NEW_GAME_CONFIRM_KEYS")), CONFIRM_EN, "main.NEW_GAME_CONFIRM_KEYS is the warning")
	_d._cleanup(main)


## Boot the demo, file shift one, stop on its end card. Returns main, detached
## from the tree so a restart's scene reload does not happen.
func _card(a, tag: String):
	var root := "user://saves_test_ng_confirm_%s_%d" % [tag, Time.get_ticks_usec()]
	var main = _d._boot(a, root)
	if main == null:
		return null
	main._dismiss_title()
	_d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
	var card: Dictionary = _d._pump_to_card(main)
	var found := RegEx.create_from_string(FS1).search(String(card.get("body", "")))
	a.is_true(found != null, "[%s] the demo card shows its FS1 code" % tag)
	a.is_true(main._demo_end_up, "[%s] the demo end card is up" % tag)
	_d._detach(main)
	_words_out(main)
	return main


## The card's words all out and no veil, as after a moment on screen.
func _words_out(main) -> void:
	main.dialogue._finish_reveal()
	main.dialogue._veiling = false


func _kept(main) -> bool:
	return String(main.progress.call("shift_one_code")) != "" \
		and String(main.saves.peek_chapter_id().get("chapter_id", "")) != ""


func _pad(button: int) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


func _keyboard_two_presses(a) -> void:
	var main = _card(a, "kb")
	if main == null:
		return
	var code := String(main.progress.call("shift_one_code"))
	a.equals(String(main.dialogue.ceremony_keys), main.tr(main.NEW_GAME_KEYS), "kb: before any press the row says R new game")
	main._unhandled_input(_d._key(KEY_R))
	a.is_true(_kept(main), "kb: the first R erases nothing (save and code kept)")
	a.equals(String(main.progress.call("shift_one_code")), code, "kb: ...the same code")
	a.equals(main.progress.consume_replay_request(), {}, "kb: ...and asks for no new game")
	a.equals(String(main.dialogue.ceremony_keys), main.tr(CONFIRM_EN), "kb: ...the row turns into the warning")
	a.is_true(main.dialogue.ceremony_row_text().contains(main.tr(main.FORM_KEY)), "kb: ...with the O form pair still on it")
	a.is_true(main._demo_end_up and main.dialogue.visible, "kb: ...and the card stays up")
	main._unhandled_input(_d._key(KEY_R))
	a.equals(String(main.saves.peek_chapter_id().get("chapter_id", "")), "", "kb: the second R clears the save")
	a.equals(String(main.progress.call("shift_one_code")), "", "kb: ...and the kept code")
	a.equals(main.progress.consume_replay_request(), {"chapter_index": 0, "pillars": []}, "kb: ...and asks for a new game in shift one")
	_d._cleanup(main)


func _pad_two_presses(a) -> void:
	var main = _card(a, "pad")
	if main == null:
		return
	main._unhandled_input(_pad(JOY_BUTTON_BACK))
	a.is_true(_kept(main), "pad: the first BACK erases nothing")
	a.equals(main.progress.consume_replay_request(), {}, "pad: ...and asks for no new game")
	a.equals(String(main.dialogue.ceremony_keys), main.tr(CONFIRM_EN), "pad: ...the row turns into the warning")
	main._unhandled_input(_pad(JOY_BUTTON_BACK))
	a.equals(String(main.progress.call("shift_one_code")), "", "pad: the second BACK erases the code")
	a.equals(main.progress.consume_replay_request(), {"chapter_index": 0, "pillars": []}, "pad: ...and asks for a new game")
	_d._cleanup(main)
	InputGlyphs.pad = false
	# Mixed devices: R warns, BACK confirms.
	var mixed = _card(a, "mixed")
	if mixed == null:
		return
	mixed._unhandled_input(_d._key(KEY_R))
	a.is_true(_kept(mixed), "mixed: R warns, erases nothing")
	mixed._unhandled_input(_pad(JOY_BUTTON_BACK))
	a.equals(String(mixed.progress.call("shift_one_code")), "", "mixed: BACK after R erases the code")
	_d._cleanup(mixed)
	InputGlyphs.pad = false


func _echo_is_not_a_press(a) -> void:
	var main = _card(a, "echo")
	if main == null:
		return
	main._unhandled_input(_d._key(KEY_R))
	var echo := _d._key(KEY_R) as InputEventKey
	echo.echo = true
	for i in 5:
		main._unhandled_input(echo)
	a.is_true(_kept(main), "echo: holding R after the first press erases nothing")
	a.equals(main.progress.consume_replay_request(), {}, "echo: ...and asks for no new game")
	_d._cleanup(main)


func _card_again_is_unwarned(a) -> void:
	var main = _card(a, "again")
	if main == null:
		return
	main._unhandled_input(_d._key(KEY_R))
	a.equals(String(main.dialogue.ceremony_keys), main.tr(CONFIRM_EN), "again: warned after one R")
	# ENTER / ESC on the card: it comes back.
	main.dialogue.dismiss()
	main._on_dialogue_dismissed()
	a.is_true(main._demo_end_up and main.dialogue.visible, "again: the card is up again")
	a.equals(String(main.dialogue.ceremony_keys), main.tr(main.NEW_GAME_KEYS), "again: ...unwarned, the row says R new game")
	a.equals(main.dialogue.ceremony_warning, false, "again: ...and not in the warning's colour")
	_words_out(main)
	main._unhandled_input(_d._key(KEY_R))
	a.is_true(_kept(main), "again: one R on the card shown again erases nothing")
	a.equals(main.progress.consume_replay_request(), {}, "again: ...and asks for no new game")
	_d._cleanup(main)


func _title_while_warned(a) -> void:
	var main = _card(a, "title")
	if main == null:
		return
	main._unhandled_input(_d._key(KEY_R))
	main._unhandled_input(_pad(JOY_BUTTON_B))
	a.is_true(not main._demo_end_up, "title: B while warned leaves the card for the title")
	a.is_true(_kept(main), "title: ...and erases nothing")
	a.equals(main.progress.consume_replay_request(), {}, "title: ...and asks for no new game")
	_d._cleanup(main)
	InputGlyphs.pad = false


func _cues(main) -> int:
	var n := 0
	for p in main.find_children("*", "AudioStreamPlayer", true, false):
		var player := p as AudioStreamPlayer
		if player.stream != null and player.stream.resource_path == ARM_CUE:
			n += 1
	return n


func _signal_of_the_warning(a) -> void:
	var main = _card(a, "signal")
	if main == null:
		return
	a.equals(main.dialogue.ceremony_warning, false, "signal: unwarned, the row is not a warning")
	a.equals(main.dialogue.ceremony_ink(), UiPalette.DIM, "signal: ...and ceremony_ink() returns DIM (the drawn colour is pinned in test_warning_ink.gd)")
	var before := _cues(main)
	main._unhandled_input(_d._key(KEY_R))
	a.equals(main.dialogue.ceremony_warning, true, "signal: the first R makes the row a warning")
	a.equals(main.dialogue.ceremony_ink(), UiPalette.DANGER, "signal: ...and ceremony_ink() returns DANGER (the drawn colour is pinned in test_warning_ink.gd)")
	a.equals(_cues(main) - before, 1, "signal: ...and sounds ui_arm.wav once")
	_d._cleanup(main)


func _hidden_row_takes_no_r(a) -> void:
	var main = _card(a, "hidden")
	if main == null:
		return
	main.dialogue._revealing = true
	a.equals(main.dialogue.ceremony_keys_shown(), false, "hidden: while the words type out the key row is not shown")
	main._unhandled_input(_d._key(KEY_R))
	main._unhandled_input(_d._key(KEY_R))
	main._unhandled_input(_pad(JOY_BUTTON_BACK))
	a.is_true(_kept(main), "hidden: R, R, BACK while the row is hidden erase nothing")
	a.equals(main.progress.consume_replay_request(), {}, "hidden: ...and ask for no new game")
	a.equals(main.dialogue.ceremony_warning, false, "hidden: ...and do not warn")
	main.dialogue._revealing = false
	main.dialogue._veiling = true
	a.equals(main.dialogue.ceremony_keys_shown(), false, "hidden: under the veil the key row is not shown")
	main._unhandled_input(_d._key(KEY_R))
	a.equals(main.dialogue.ceremony_warning, false, "hidden: R under the veil does not warn")
	main.dialogue._veiling = false
	a.equals(main.dialogue.ceremony_keys_shown(), true, "hidden: words out, the key row is shown")
	main._unhandled_input(_d._key(KEY_R))
	a.equals(main.dialogue.ceremony_warning, true, "hidden: ...and R now warns")
	a.is_true(_kept(main), "hidden: ...erasing nothing yet")
	_d._cleanup(main)
	InputGlyphs.pad = false


func _text(a) -> void:
	var pot := FileAccess.get_file_as_string("res://localization/ui.pot")
	a.is_true(pot.contains("msgid \"%s\"" % CONFIRM_EN), "ui.pot lists the warning")
	for code in LANGS:
		TranslationServer.set_locale(code)
		var t := String(TranslationServer.translate(CONFIRM_EN))
		a.is_true(not t.is_empty() and t != CONFIRM_EN, "%s: the warning is translated" % code)
		a.is_true(t.begins_with("R "), "%s: the warning starts with the key R" % code)
		var pairs := KeyHintRow.parse(t)
		a.equals(pairs.size(), 1, "%s: the warning reads as one key pair" % code)
		if EXACT.has(code):
			a.equals(t, String(EXACT[code]), "%s: the warning in the file's own words" % code)
		for digit in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "$", "%", "·"]:
			a.is_true(not t.contains(digit), "%s: the warning carries no '%s'" % [code, digit])
	# zh_CN keeps 完成码 for the FRG completion code; the FS1 code is 第一班码,
	# on the card and in the warning alike.
	TranslationServer.set_locale("zh_CN")
	var fs1 := String(TranslationServer.translate("SHIFT ONE CODE: %s"))
	a.equals(fs1, "第一班码：%s", "zh_CN: the FS1 code is 第一班码")
	a.is_true(not String(TranslationServer.translate(CONFIRM_EN)).contains("完成码"), "zh_CN: the warning does not call it 完成码")
	TranslationServer.set_locale("en")


## The warned row, form pair included, in each language: no wider than the
## card's key row (dialogue_panel.CEREMONY_KEY, 600 px at size 12).
func _row_fits(a) -> void:
	for code in ["en"] + LANGS:
		var root := "user://saves_test_ng_confirm_fit_%s_%d" % [code, Time.get_ticks_usec()]
		var s := SettingsService.new(root + "_settings.json")
		s.set_language(code)
		s.save_settings()
		var main = _d._boot(a, root)
		if main == null:
			continue
		FontFallbacks.apply("" if code == "en" else code)
		main._dismiss_title()
		_d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
		_d._pump_to_card(main)
		_d._detach(main)
		_words_out(main)
		main._unhandled_input(_d._key(KEY_R))
		var row := String(main.dialogue.ceremony_row_text())
		# Batch 58: the row's text carries a grammar tag on the warning's key, so
		# compare what is drawn: the first pair's keys and words.
		var shown := KeyHintRow.parse(row)
		var meant := KeyHintRow.parse(String(main.tr(CONFIRM_EN)))
		a.is_true(not shown.is_empty() and not meant.is_empty() and shown[0][0] == meant[0][0]
			and String(shown[0][1]) == String(meant[0][1]), "[%s] the warned row shows the warning" % code)
		var font: Font = main.dialogue.get_theme_default_font()
		a.is_true(font != null, "[%s] the panel has a font" % code)
		if font != null:
			var width := KeyHintRow.line_width(font, row, 12)
			a.is_true(width <= DialoguePanelScript.CEREMONY_KEY.size.x,
				"[%s] the warned row fits: %.0f <= %.0f px" % [code, width, DialoguePanelScript.CEREMONY_KEY.size.x])
		_d._cleanup(main)
		FontFallbacks.apply("")
	TranslationServer.set_locale("en")
