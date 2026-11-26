extends RefCounted

## Batch 58 (written by Claude, Game Lab, from the spec before Cursor's run).
## Seen on screen 26/11: after the first R on the demo's end card the warning
## row stayed DIM grey, because KeyHintRow.pair_tint() keeps only the alpha of
## the row's ink. Batch 57's test read dialogue.ceremony_ink(), not what is
## drawn. This test reads what the drawing code uses: KeyHintRow.parse() of
## the row's text, then KeyHintRow.pair_tint() of each pair.
##
## Spec:
## - KeyHintRow.DANGER_TAG is a one-character tag in the hint grammar; a key
##   word ending in it parses with tag "danger", and pair_tint() of such a
##   pair is UiPalette.DANGER (with the row ink's alpha). The tag is grammar,
##   never drawn: the pair's keys and words carry no tag character.
## - The existing tags and untagged pairs draw as before (cost, free, shut, DIM).
## - On the demo card, while warned, the warning pair of
##   dialogue.ceremony_row_text() parses with tag "danger"; the form pair
##   ("O ...") does not. Unwarned, no pair of the row is "danger".
## - dialogue.ceremony_keys stays the plain translated warning (no tag in it).
## - The warned row's drawn width is the same with or without the tag.

const Demo := preload("res://tests/test_demo_shift1.gd")
const Confirm := preload("res://tests/test_new_game_confirm.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const UiPalette := preload("res://scripts/ui/ui_palette.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const SettingsService := preload("res://scripts/app/settings_service.gd")

var _c = null


func run(a) -> void:
	_grammar(a)
	_c = Confirm.new()
	_c._d = Demo.new()
	_c._d._S = load("res://scripts/app/settings_service.gd")
	_c._d._read_chapter_ids(a)
	_c._d._pin(1)
	InputGlyphs.pad = false
	_demo_row(a)
	_c._d._pin(-1)
	InputGlyphs.pad = false
	TranslationServer.set_locale("en")


func _rgb(c: Color) -> Color:
	return Color(c.r, c.g, c.b, 1.0)


func _grammar(a) -> void:
	var script: GDScript = load("res://scripts/ui/key_hint_row.gd")
	var tag := String(script.get_script_constant_map().get("DANGER_TAG", ""))
	a.equals(tag.length(), 1, "KeyHintRow.DANGER_TAG is one character")
	if tag.length() != 1:
		return
	for other in [KeyHintRow.COST_TAG, KeyHintRow.FREE_TAG, KeyHintRow.SHUT_TAG, " ", "/", "·"]:
		a.is_true(tag != other, "DANGER_TAG is not '%s'" % other)
	var ink := Color(0.5, 0.5, 0.5, 0.6)
	var pairs := KeyHintRow.parse("R%s again erases this run · O open the form" % tag)
	a.equals(pairs.size(), 2, "a tagged row parses into its two pairs")
	if pairs.size() == 2:
		a.equals(pairs[0][0], ["R"], "the tagged key is R, the tag not part of it")
		a.equals(String(pairs[0][1]), "again erases this run", "...and its words carry no tag")
		a.equals(String(pairs[0][2]), "danger", "...and its tag is danger")
		var tint: Color = KeyHintRow.pair_tint(pairs[0], ink)
		a.equals(_rgb(tint), _rgb(UiPalette.DANGER), "a danger pair is drawn in UiPalette.DANGER")
		a.is_true(is_equal_approx(tint.a, ink.a), "...with the row's alpha")
		a.equals(String(pairs[1][2]), "", "the next pair is untagged")
		a.equals(_rgb(KeyHintRow.pair_tint(pairs[1], ink)), _rgb(UiPalette.DIM), "...and drawn DIM as before")
	# The old tags are unchanged.
	var old := KeyHintRow.parse("ENTER! commit · ESC~ back · ENTER# locked · E look")
	if old.size() == 4:
		a.equals(_rgb(KeyHintRow.pair_tint(old[0], ink)), _rgb(UiPalette.COST), "cost still COST")
		a.equals(_rgb(KeyHintRow.pair_tint(old[1], ink)), _rgb(UiPalette.FREE), "free still FREE")
		a.equals(_rgb(KeyHintRow.pair_tint(old[2], ink)), _rgb(UiPalette.FAINT), "shut still FAINT")
		a.equals(_rgb(KeyHintRow.pair_tint(old[3], ink)), _rgb(UiPalette.DIM), "untagged still DIM")
	else:
		a.is_true(false, "the old grammar still parses into four pairs")


func _demo_row(a) -> void:
	for code in ["en", "vi", "ja"]:
		var root := "user://saves_test_warning_ink_%s_%d" % [code, Time.get_ticks_usec()]
		var s = SettingsService.new(root + "_settings.json")
		s.set_language(code)
		s.save_settings()
		var main = _c._d._boot(a, root)
		if main == null:
			continue
		main._dismiss_title()
		_c._d._file_shift_one(main, String(((main.content.get("reports", []) as Array)[1] as Dictionary).get("id", "")))
		_c._d._pump_to_card(main)
		_c._d._detach(main)
		_c._words_out(main)
		a.is_true(main._demo_end_up, "[%s] the demo end card is up" % code)
		var plain := KeyHintRow.parse(String(main.dialogue.ceremony_row_text()))
		for pair in plain:
			a.is_true(String(pair[2]) != "danger", "[%s] unwarned: no pair of the row is danger" % code)
		var font: Font = main.dialogue.get_theme_default_font()
		main._unhandled_input(_c._d._key(KEY_R))
		var warning := String(main.tr(main.NEW_GAME_CONFIRM_KEYS))
		a.equals(String(main.dialogue.ceremony_keys), warning, "[%s] ceremony_keys is the plain warning" % code)
		var row := String(main.dialogue.ceremony_row_text())
		var pairs := KeyHintRow.parse(row)
		a.equals(pairs.size(), 2, "[%s] the warned row is the warning and the form pair" % code)
		if pairs.size() == 2:
			a.equals(String(pairs[0][2]), "danger", "[%s] the warning pair is danger" % code)
			a.equals(_rgb(KeyHintRow.pair_tint(pairs[0], Color(1, 1, 1, 1))), _rgb(UiPalette.DANGER),
				"[%s] ...drawn in DANGER" % code)
			a.equals(String(pairs[1][2]), "", "[%s] the form pair is not danger" % code)
			a.equals(pairs[0][0], ["R"], "[%s] the warning's key is R" % code)
		var untagged := warning + " · " + String(main.dialogue.form_pair)
		if font != null:
			a.equals(KeyHintRow.line_width(font, row, 12), KeyHintRow.line_width(font, untagged, 12),
				"[%s] the tag adds no width" % code)
		# Shown again: unwarned, nothing danger.
		main.dialogue.dismiss()
		main._on_dialogue_dismissed()
		for pair in KeyHintRow.parse(String(main.dialogue.ceremony_row_text())):
			a.is_true(String(pair[2]) != "danger", "[%s] shown again: no pair is danger" % code)
		_c._d._cleanup(main)
	TranslationServer.set_locale("en")
