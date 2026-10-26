extends RefCounted

## Words the game draws itself - not in a wrapping label, so nothing wraps
## them and nothing reports when they run long - have to fit where they are
## drawn, in every language the game offers. test_text_fits_panels measures
## the story text and the panels' labels; these are the rest, found on the
## Spanish and Portuguese captures (18/10): the pause menu's row note ran off
## the right edge, and the recorded briefing's AUDIO LOG lost its last
## letters under the scope. And the title's armed entries - NEW GAME and a
## REPLAY SHIFT asking again - drawn without a width: in five languages the
## armed NEW GAME ran past its plate (QA, 26/10).

const SettingsService := preload("res://scripts/app/settings_service.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const PauseCanvas := preload("res://scripts/ui/pause_canvas.gd")
const DialoguePanel := preload("res://scripts/ui/dialogue_panel.gd")
const InputGlyphs := preload("res://scripts/ui/input_glyphs.gd")
const TitleMenu := preload("res://scripts/ui/title_menu.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const SIZE := 12
const SCREEN_W := 640.0


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var font := ThemeDB.fallback_font
	var theme := load("res://assets/ui/forge_theme.tres") as Theme
	if theme != null and theme.default_font != null:
		font = theme.default_font
	var probe = SettingsService.new("user://drawn_words_fit_%d.json" % Time.get_ticks_usec())
	for code in probe.available_codes():
		TranslationServer.set_locale(String(code))
		var tag := "[%s] " % code
		_check_pause_menu(a, tree, font, tag)
		_check_recording_face(a, font, tag)
		_check_title_armed(a, font, tag, String(code))
	TranslationServer.set_locale(SettingsService.SOURCE_LANGUAGE)
	FontFallbacks.apply(SettingsService.SOURCE_LANGUAGE)


## The armed entries are drawn from the plate's text inset with no width, so
## they have to fit the room a label gets there (title_menu: CARD_W - 20).
func _check_title_armed(a, font: Font, tag: String, code: String) -> void:
	FontFallbacks.apply(code)
	var room := TitleMenu.CARD_W - 20.0
	for line in [tr("NEW GAME — again to erase your record"),
			tr("REPLAY SHIFT %d — again to erase your run") % 3]:
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		a.is_true(w <= room, "%sThe title's armed entry fits its plate (%d px of %d): %s" % [tag, w, room, line])


## The row note under the rows, drawn as keycaps from the hint label's left
## edge: every row's, within the label. The chips, the controls legend and
## the footer as the canvas lays them out.
func _check_pause_menu(a, tree: SceneTree, font: Font, tag: String) -> void:
	var menu = (load("res://scenes/ui/pause_menu.tscn") as PackedScene).instantiate()
	tree.root.add_child(menu)
	var settings = SettingsService.new("user://drawn_words_menu_%d.json" % Time.get_ticks_usec())
	menu.configure(settings)
	var hint := menu.get_node("Root/RowsHint") as Label
	for index in menu._rows.size():
		menu.selected = index
		menu._refresh()
		var width := KeyHintRow.line_width(font, hint.text, SIZE)
		a.is_true(width <= hint.size.x,
			"%sThe pause menu's note on row %d fits under the rows (%d px of %d): %s"
			% [tag, index, width, hint.size.x, hint.text])
	var canvas = PauseCanvas.new()
	var chip_w := floorf((PauseCanvas.METER_W - 2 * PauseCanvas.CHIP_GAP) / 3.0)
	for word in ["WINDOW", "FILL", "CRISP", "MOVING", "STEADY", "ON", "OFF"]:
		var room := chip_w if word in ["WINDOW", "FILL", "CRISP"] else floorf((PauseCanvas.METER_W - PauseCanvas.CHIP_GAP) / 2.0)
		var w := font.get_string_size(tr(word), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		a.is_true(w <= room - 2.0, "%sThe %s chip holds its word (%d px of %d)" % [tag, word, w, room])
	for line in PauseCanvas.KEY_ROWS:
		var width := -22.0
		for item in line:
			width += canvas._pair_width(font, InputGlyphs.keys(item[0]), tr(item[1])) + 22.0
		a.is_true(width <= PauseCanvas.LEGEND.size.x - 8.0,
			"%sA controls legend row fits its frame (%d px of %d)" % [tag, width, PauseCanvas.LEGEND.size.x])
	for armed in [false, true]:
		var width := 0.0
		for pair in PauseCanvas.footer(armed, false):
			width += canvas._pair_width(font, pair[0], String(pair[1])) + 24.0
		a.is_true(width <= SCREEN_W - 2.0 * PauseCanvas.MARGIN,
			"%sThe pause footer%s fits between the margins (%d px)" % [tag, " (armed)" if armed else "", width])
	canvas.free()
	settings.clear()
	tree.root.remove_child(menu)
	menu.free()


## The recorded briefing's face: REC beside its lamp, AUDIO LOG centred
## under the scope, both inside the face (dialogue_panel FACE square).
func _check_recording_face(a, font: Font, tag: String) -> void:
	var face := DialoguePanel.FACE
	var log_w := font.get_string_size(tr("AUDIO LOG"), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	a.is_true(log_w <= face - 4.0, "%sAUDIO LOG fits under the scope (%d px of %d)" % [tag, log_w, face])
	var rec_w := font.get_string_size(tr("REC"), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	a.is_true(13.0 + rec_w <= face - 4.0, "%sREC fits beside its lamp (%d px)" % [tag, rec_w])
