extends RefCounted

## Lô 20 (hidden, lead 3, written before any fix): the case board's hint row
## fits its box in every offered language, at every TEXT SIZE, on every device
## the row can name (keyboard, pad, mouse), measured with the CJK fallback the
## game applies on a LANGUAGE change. Seen on web 73/74: ja at 150% drew
## "~ここでは時" with the rest cut at the right edge. On 2c467e5..c0c666a the
## row needs 710 px (ja), 709 (ru), 664 (es), 657 (de), 653 (fr), 617 (vi)
## at 150% against a 608-px box.
##
## Wanted: where the row at the text size's px would not fit, the row is drawn
## at the largest whole px size (not under 12) at which it fits; where it fits,
## it keeps the text size's px.

const SettingsService := preload("res://scripts/app/settings_service.gd")
const BoardCanvas := preload("res://scripts/ui/board_canvas.gd")
const KeyHintRow := preload("res://scripts/ui/key_hint_row.gd")
const FontFallbacks := preload("res://scripts/app/font_fallbacks.gd")
const TOLERANCE_PX := 2.0


func run(a) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var board = (load("res://scenes/ui/case_board.tscn") as PackedScene).instantiate()
	tree.root.add_child(board)
	var hint_label := board.get_node("HintLabel") as Label
	var keys_node := board.get_node("HintKeys") as Control
	var font: Font = keys_node.get_theme_default_font()
	a.is_true(font != null, "The hint row has a font to draw with")
	if font == null:
		return
	var was_pad := InputGlyphs.pad
	var was_mouse := InputGlyphs.mouse
	var offered: Array = SettingsService.new("user://hint_fits_%d.json" % Time.get_ticks_usec()).available_codes()
	a.is_true(offered.has("ja") and offered.has("ru"), "ja and ru are offered")
	for code in offered:
		TranslationServer.set_locale(String(code))
		# As SettingsService does on a LANGUAGE change: the chosen CJK face first.
		FontFallbacks.apply(String(code))
		for step in SettingsService.TEXT_SCALES:
			var scale := float(step)
			var full := BoardCanvas.font_size_for(scale)
			var pct := "%d%%" % roundi(scale * 100.0)
			board.set_text_scale(scale)
			for device in ["keyboard", "pad", "mouse"]:
				InputGlyphs.pad = device == "pad"
				InputGlyphs.mouse = device == "mouse"
				board.refresh_glyphs()
				var at := "[%s] %s, %s:" % [code, pct, device]
				var text := hint_label.text
				var box: Rect2 = board.board_frame()["hint"]
				a.equals(Rect2(hint_label.position, hint_label.size), box, "%s the hint label keeps the frame's hint rect" % at)
				var fs := hint_label.get_theme_font_size("font_size")
				a.is_true(fs >= 12 and fs <= full, "%s the row's px (%d) lies between 12 and the text size's %d" % [at, fs, full])
				var need := KeyHintRow.line_width(font, text, fs)
				a.is_true(need <= box.size.x + TOLERANCE_PX,
					"%s the hint row needs %dpx at %d px but its box gives %dpx" % [at, int(need), fs, int(box.size.x)])
				if KeyHintRow.line_width(font, text, full) <= box.size.x:
					a.equals(fs, full, "%s the row fits at full size, so it keeps %d px" % [at, full])
				elif fs < full:
					a.is_true(KeyHintRow.line_width(font, text, fs + 1) > box.size.x,
						"%s %d px is the largest size that fits (%d px would fit too)" % [at, fs, fs + 1])
				# The ESC pair a click closes the board on is where the row draws it: inside the box.
				var close: Rect2 = board._close_pair_rect()
				a.is_true(close.has_area(), "%s the ESC pair is found" % at)
				a.is_true(close.position.x >= box.position.x - TOLERANCE_PX and close.end.x <= box.end.x + TOLERANCE_PX,
					"%s the ESC pair (%d..%d) lies inside the box (%d..%d)" % [
						at, int(close.position.x), int(close.end.x), int(box.position.x), int(box.end.x)])
	# ja at 150% shrinks; back in English the row is full size again.
	TranslationServer.set_locale("ja")
	FontFallbacks.apply("ja")
	InputGlyphs.pad = false
	InputGlyphs.mouse = false
	board.set_text_scale(1.5)
	board.refresh_glyphs()
	a.is_true(hint_label.get_theme_font_size("font_size") < BoardCanvas.font_size_for(1.5),
		"ja at 150% draws its row smaller than 18 px")
	TranslationServer.set_locale("en")
	FontFallbacks.apply("en")
	board.refresh_glyphs()
	a.equals(hint_label.get_theme_font_size("font_size"), BoardCanvas.font_size_for(1.5),
		"Back in English at 150% the row is 18 px again")
	board.set_text_scale(1.0)
	a.equals(hint_label.get_theme_font_size("font_size"), 12, "At 100% the row is 12 px")
	InputGlyphs.pad = was_pad
	InputGlyphs.mouse = was_mouse
	board.refresh_glyphs()
	tree.root.remove_child(board)
	board.free()
