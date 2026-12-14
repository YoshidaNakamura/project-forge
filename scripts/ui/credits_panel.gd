extends CanvasLayer

## Who made this, with what, and under which licence.
##
## A studio release closes the loop on its own making: the game's name and
## maker, what was made for it, what was AI-assisted (the store page says so;
## the game should too), and the engine it stands on. Godot is MIT-licensed,
## and the MIT licence asks that its notice travel with every copy - so the
## notice here is the engine's own, read from Engine.get_license_text() rather
## than pasted in, and cannot drift from the build it ships in.
##
## Opened from the title with C (or a click on its hint); any of ESC, ENTER,
## C or a click closes it. The notice scrolls with up/down and the wheel.

signal closed

const SettingsService := preload("res://scripts/app/settings_service.gd")

const INK := UiPalette.INK
const DIM := UiPalette.DIM
const FAINT := UiPalette.FAINT
const AMBER := UiPalette.COST
const NIGHT := Color(0.02, 0.03, 0.05, 1.0)

const MADE_FOR := "Music: SRG774, Joth, Tsorthan Grove, Memoraphile (OpenGameArt, CC0). Sound, type, interface, characters and rooms: made by this game's own scripts."  # i18n
const ASSISTED := "Written with an AI assistant (Claude): the story and all the code. AI images (Gemini): the room backdrops, repainted from our own renders, the portraits and the cover."  # i18n
## A translation says what made it (docs/i18n-plan.md, Honesty). English is
## the original, so in English this line is not shown: it appears only in a
## language whose catalogue translates it, worded in that language.
const MACHINE_MADE := "This translation is machine-made (AI)."  # i18n
const COPYRIGHT := "© 2026 GSMstudio. All rights reserved. Do not decompile or reverse-engineer."
## The studio's own links (T41, Minh 14/12), under the notice; the same in
## every language, and not on a build for another store (it points off the store).
const STUDIO_LINKS := "gsmwave.com · gsmstudio.itch.io"
## The engine's heading: everything above it ends before this.
const ENGINE_Y := 176.0
const SCROLL_STEP := 28.0

var _root: Control


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = NIGHT
	shade.size = Vector2(640, 360)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)

	_line("PROJECT FORGE", Vector2(0, 22), 24, INK, 640, HORIZONTAL_ALIGNMENT_CENTER)
	_line(tr("A GSMSTUDIO GAME"), Vector2(0, 52), 12, UiPalette.HEAD, 640, HORIZONTAL_ALIGNMENT_CENTER, true)
	# Each wrapped line starts where the one above ends (T42: the music line
	# grew to two lines and the AI line was drawn over its second line).
	var made := _wrapped(tr(MADE_FOR), Vector2(64, 72), 512, DIM)
	var assisted := _wrapped(tr(ASSISTED), Vector2(64, made.position.y + _text_height(made) + 2.0), 512, DIM)
	if tr(MACHINE_MADE) != MACHINE_MADE:
		var note := _wrapped(tr(MACHINE_MADE), Vector2(64, assisted.position.y + _text_height(assisted) + 2.0), 512, DIM)
		note.name = "TranslationNote"
	_line(tr("MADE WITH THE GODOT ENGINE"), Vector2(0, ENGINE_Y), 12, UiPalette.HEAD, 640, HORIZONTAL_ALIGNMENT_CENTER, true)

	var notice := RichTextLabel.new()
	notice.name = "LicenseNotice"
	# The notice keeps its own line breaks (about 80 characters); a column
	# that wide, centred, reads as a document rather than a ragged edge.
	notice.position = Vector2(138, 194)
	notice.size = Vector2(368, 90)
	notice.scroll_active = true
	notice.bbcode_enabled = false
	notice.add_theme_font_size_override("normal_font_size", 12)
	notice.add_theme_color_override("default_color", UiPalette.DIM)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.text = Engine.get_license_text() + "\n\n" + font_notice()
	_root.add_child(notice)

	# Whose the game is, before the beta goes public (D4, 06/11). A legal
	# notice, so it stays in English in every language.
	if not SettingsService.store_build():
		var links := _line(STUDIO_LINKS, Vector2(0, 292), 12, UiPalette.HEAD, 640, HORIZONTAL_ALIGNMENT_CENTER)
		links.name = "StudioLinks"

	var rights := _line(COPYRIGHT, Vector2(0, 310), 12, DIM, 640, HORIZONTAL_ALIGNMENT_CENTER)
	rights.name = "Copyright"

	var hint := _line(tr("ESC back"), Vector2(0, 330), 12, DIM, 640, HORIZONTAL_ALIGNMENT_CENTER)
	hint.name = "Hint"
	var keys := preload("res://scripts/ui/key_hint_row.gd").new()
	keys.name = "HintKeys"
	keys.source_path = NodePath("../Hint")
	_root.add_child(keys)


## Where the words above the engine's heading end: the tests hold it above
## ENGINE_Y in every language the game offers.
func text_bottom() -> float:
	var bottom := 0.0
	for child in _root.get_children() if _root != null else []:
		var label := child as Label
		if label != null and label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			bottom = maxf(bottom, label.position.y + _text_height(label))
	return bottom


## Chinese and Japanese are drawn by Fusion Pixel Font (Forge Pixel's
## fallback, scripts/app/font_fallbacks.gd); its licence asks that its
## notice travel with the game, so it follows the engine's.
const FONT_LICENSE := "res://assets/fonts/licenses/fusion-pixel/OFL.txt"
const FONT_SOURCE := "github.com/TakWolf/fusion-pixel-font"


static func font_notice() -> String:
	var text := FileAccess.get_file_as_string(FONT_LICENSE)
	var heading := TranslationServer.translate("Chinese and Japanese type: Fusion Pixel Font by TakWolf\n(%s), cut to the characters this game prints.") % FONT_SOURCE  # i18n
	return heading + "\n\n" + text


## The engine's licence as shown - the tests hold the screen to it.
func license_text() -> String:
	if _root == null:
		return ""
	var notice := _root.get_node_or_null("LicenseNotice") as RichTextLabel
	return notice.text if notice != null else ""


func _unhandled_input(event: InputEvent) -> void:
	var notice := _root.get_node_or_null("LicenseNotice") as RichTextLabel
	if notice != null:
		var bar := notice.get_v_scroll_bar()
		var scrolled := false
		if event.is_action_pressed("ui_down", true):
			bar.value += SCROLL_STEP
			scrolled = true
		elif event.is_action_pressed("ui_up", true):
			bar.value -= SCROLL_STEP
			scrolled = true
		else:
			var wheel := event as InputEventMouseButton
			if wheel != null and wheel.pressed:
				if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					bar.value += SCROLL_STEP
					scrolled = true
				elif wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
					bar.value -= SCROLL_STEP
					scrolled = true
		if scrolled:
			var viewport := get_viewport()
			if viewport != null:
				viewport.set_input_as_handled()
			return

	var click := event as InputEventMouseButton
	var key := event as InputEventKey
	var leave := (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) \
		or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") \
		or (key != null and key.pressed and not key.echo and key.keycode == KEY_C)
	if not leave:
		return
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
	closed.emit()
	queue_free()


func _line(text: String, at: Vector2, size: int, color: Color, width: float,
		align: HorizontalAlignment, wide := false) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = Vector2(width, size + 4)
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if wide and ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		label.add_theme_font_override("font", load("res://assets/fonts/forge_pixel_wide.tres"))
	_root.add_child(label)
	return label


func _text_height(label: Label) -> float:
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	var spacing := float(label.get_theme_constant("line_spacing"))
	# Measured from the text, not label.get_line_count(): a Label counts its
	# lines only once a frame has laid it out, and the panel is placed in
	# _ready, before any frame (it said 1 line for a 2-line text, T42).
	var lines := font.get_multiline_string_size(label.text, label.horizontal_alignment, label.size.x, size).y / font.get_height(size)
	lines = maxf(1.0, roundf(lines))
	return lines * (font.get_height(size) + spacing) - spacing


func _wrapped(text: String, at: Vector2, width: float, color: Color) -> Label:
	var label := Label.new()
	# Wrap before sizing: an unwrapped label clamps its size up to the full
	# line, and the width set here would be lost to it.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.position = at
	label.size = Vector2(width, 28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", color)
	_root.add_child(label)
	return label
