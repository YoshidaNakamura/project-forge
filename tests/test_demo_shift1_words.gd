extends RefCounted

## The demo's two new lines in every language (batch 43; written by Claude
## before Cursor's translation run): listed in ui.pot, translated in the eight
## .po files, and the demo end card and the later-save notice fit on screen
## in every offered language at every text size. The characters are checked
## against the cut CJK faces by tests/test_cjk_coverage.gd.

const Demo := preload("res://tests/test_demo_shift1.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const TextFits := preload("res://tests/test_text_fits_panels.gd")
const DialoguePanelScript := preload("res://scripts/ui/dialogue_panel.gd")
const FS1 := Demo.FS1
const DEMO_END_EN := Demo.DEMO_END_EN
const LATER_SAVE_EN := Demo.LATER_SAVE_EN
const LANGS := Demo.LANGS

var _d = null


func run(a) -> void:
	_d = Demo.new()
	_d._S = load("res://scripts/app/settings_service.gd")
	_d._pin(1)
	_text(a)
	_fits(a)
	_d._pin(-1)
	TranslationServer.set_locale("en")


func _text(a) -> void:
	var pot := FileAccess.get_file_as_string("res://localization/ui.pot")
	for en in [DEMO_END_EN, LATER_SAVE_EN]:
		a.is_true(pot.contains("msgid \"%s\"" % en.replace("\"", "\\\"")), "ui.pot lists '%s'" % en.left(30))
	for code in LANGS:
		TranslationServer.set_locale(code)
		for en in [DEMO_END_EN, LATER_SAVE_EN]:
			var t := String(TranslationServer.translate(en))
			a.is_true(not t.is_empty() and t != en, "%s: '%s' is translated" % [code, en.left(30)])
			if en == LATER_SAVE_EN:
				a.is_true(t.contains(String(TranslationServer.translate("NEW GAME"))),
					"%s: the notice names NEW GAME as the menu does" % code)
			for digit in ["0", "2", "4", "5", "6", "7", "8", "9", "$", "%"]:
				a.is_true(not t.contains(digit), "%s: '%s' carries no '%s'" % [code, en.left(20), digit])
	TranslationServer.set_locale("en")


func _fits(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var fits = TextFits.new()
	var dialogue_box: Dictionary = fits._measure_label(tree, "res://scenes/ui/dialogue_panel.tscn", "BodyLabel")
	var notice_box: Dictionary = fits._measure_label(tree, "res://scenes/ui/recovery_notice.tscn", "Label")
	a.is_true(dialogue_box.has("font") and notice_box.has("font"), "the card and the notice can be measured")
	if not dialogue_box.has("font") or not notice_box.has("font"):
		return
	# The most a ceremony body may take (dialogue_panel._ceremony_body_rect):
	# CEREMONY_BODY_WIDE wide, from CEREMONY_BODY_CEILING down to 6 px above
	# the key row, less the label's 2 px of padding.
	var ceremony_box := dialogue_box.duplicate()
	ceremony_box["width"] = DialoguePanelScript.CEREMONY_BODY_WIDE
	ceremony_box["height"] = DialoguePanelScript.CEREMONY_KEY.position.y - 6.0 \
		- DialoguePanelScript.CEREMONY_BODY_CEILING - 2.0
	ceremony_box["label"] = "the ceremony body at its widest and tallest"
	# The notice's plate: 544 x 68 less its 14/10 px margins.
	notice_box["width"] = 516.0
	notice_box["height"] = 48.0
	notice_box["label"] = "recovery_notice.tscn Label"
	for code in ["en"] + LANGS:
		var root := "user://saves_test_demo_fit_%s_%d" % [code, Time.get_ticks_usec()]
		var s := SettingsService.new(root + "_settings.json")
		s.set_language(code)
		s.save_settings()
		var main = _d._boot(a, root)
		if main == null:
			continue
		FontFallbacks.apply("" if code == "en" else code)
		main._dismiss_title()
		_d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[2] as Dictionary).get("id", "")))
		var card: Dictionary = _d._pump_to_card(main)
		var body := String(card.get("body", ""))
		a.is_true(RegEx.create_from_string(FS1).search(body) != null, "[%s] the demo card shows its code" % code)
		a.is_true(body.contains(main.tr(DEMO_END_EN)), "[%s] ...and the demo line in the language" % code)
		fits._check_ceremony(a, ceremony_box, "[%s] demo" % code, "demo end card", body)
		fits._check(a, notice_box, "[%s] demo" % code, "later-save notice", main.tr(LATER_SAVE_EN))
		_d._cleanup(main)
		FontFallbacks.apply("")
	TranslationServer.set_locale("en")
