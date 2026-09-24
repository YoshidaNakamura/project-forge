extends Control

## The four doors, all in view.
##
## The decision used to be a carousel of one: a player saw a single option at
## a time and learned there was a locked door only by scrolling onto it. Now
## every option stands in a row as a card - numbered, the pick raised and lit,
## the gated one rust-coloured with a padlock - and the labels beneath read
## out the pick in full. final_choice.gd keeps the choices, the index and the
## commit; this layer only paints.
##
## The locked card carries its own reason (studio review, BUG-02): under its
## label, the line that says why - it used to float in the middle of the
## screen, away from the door it explained - over a rust hatch, and in its
## footer "ENTER locked", struck through. Pressing ENTER at it shakes the
## card two pixels three times and flashes the padlock: the refusal is felt.
##
## Each card reads the same way (studio review, UI-01): its numeral large in
## the wide face, its emblem at the right (assets/ui/choice_emblems.png - the
## log sealed to go up, the countersign's stamp, the ring's switch, the
## archive drive), the door in two lines, and one dim line of what it costs.

const INK := UiPalette.INK
const DIM := UiPalette.DIM
const FAINT := UiPalette.FAINT
const AMBER := UiPalette.COST
const RUST := UiPalette.DANGER
const FLASH := Color(1.0, 0.86, 0.74)
const CARD_FILL := Color(0.035, 0.05, 0.08, 0.94)
const PICK_FILL := Color(0.10, 0.12, 0.16, 0.97)
const LOCK_FILL := Color(0.10, 0.06, 0.05, 0.94)
const EDGE := Color(0.22, 0.27, 0.35)

const ROW_TOP := 100.0
const CARD_H := 120.0
const GAP := 8.0
const MARGIN := 16.0
const LIFT := 5.0
const PAD := 8.0
## From the card's top: the numeral's baseline, the emblem's top, the
## label's first baseline, the consequence's (or, on the locked door, the
## rule and the reason's first line, NOTE_LINES at most), the footer.
const NUMERAL_BASE := 26.0
const NUMERAL_SIZE := 24
const EMBLEM_TOP := 7.0
const EMBLEM := 16.0
const EMBLEM_ORDER := ["envelope", "stamp", "switch", "drive"]
const LABEL_BASE := 46.0
const LABEL_LINES := 2
const CONSEQUENCE_BASE := 76.0
const RULE_Y := 64.0
const NOTE_BASE := 76.0
const NOTE_LINES := 3
const LINE := 12.0
const FOOTER_INSET := 6.0
## The refusal: SHAKE px per step, one step every SHAKE_STEP_MS, then still;
## the padlock burns white and cools over FLASH_MS.
const SHAKE := [2, -2, 2, -2, 2, -2]
const SHAKE_STEP_MS := 45.0
const FLASH_MS := 320.0

var panel: Node
var _hatch: ImageTexture
var _wide: Font
var _emblems: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = owner if owner != null else get_parent().get_parent()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_hatch = _make_hatch()
	if ResourceLoader.exists("res://assets/fonts/forge_pixel_wide.tres"):
		_wide = load("res://assets/fonts/forge_pixel_wide.tres")
	if ResourceLoader.exists("res://assets/ui/choice_emblems.png"):
		_emblems = load("res://assets/ui/choice_emblems.png")


func _process(_delta: float) -> void:
	if _refusal_ms() < FLASH_MS + 60.0:
		queue_redraw()


## A card's width for `count` cards across `total` px - whole pixels, so the
## hatch and the frames sit on the grid. Shared with the text-fit test.
static func card_width(count: int, total: float) -> float:
	return floorf((total - MARGIN * 2.0 - GAP * float(count - 1)) / float(count))


func _draw() -> void:
	if panel == null or not "choices" in panel:
		return
	var choices: Array = panel.choices
	if choices.is_empty():
		return
	var font := get_theme_default_font()
	var count := choices.size()
	var card_w := card_width(count, size.x)
	var pick := wrapi(int(panel.index), 0, count)
	var refusal := _refusal_ms()
	for i in count:
		var choice: Dictionary = choices[i]
		var chosen := i == pick
		var locked := bool(choice.get("locked", false))
		var rect := Rect2(MARGIN + i * (card_w + GAP), ROW_TOP - (LIFT if chosen else 0.0), card_w, CARD_H)
		if locked and chosen:
			rect.position.x += _shake(refusal)
		# The pick is near-white (studio review, UI-01); the locked door rust.
		var edge := (RUST if locked else UiPalette.FOCUS) if chosen else (Color(RUST, 0.55) if locked else EDGE)
		draw_rect(rect, PICK_FILL if chosen and not locked else (LOCK_FILL if locked else CARD_FILL))
		if locked:
			draw_texture_rect(_hatch, rect.grow(-1.0), true)
		UiDraw.frame(self, rect, edge)
		if chosen:
			UiDraw.frame(self, rect.grow(-1.0), edge)
		# The numeral, large, top left - the padlock beside it on the gated
		# door - and the door's emblem at the right.
		var mark := (RUST if locked else UiPalette.FOCUS) if chosen else (Color(RUST, 0.7) if locked else UiPalette.HEAD)
		var numeral_font: Font = _wide if _wide != null else font
		draw_string(numeral_font, rect.position + Vector2(PAD, NUMERAL_BASE), str(i + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, NUMERAL_SIZE, mark)
		if locked:
			var lock := RUST if chosen else Color(RUST, 0.7)
			if chosen and refusal < FLASH_MS:
				lock = FLASH.lerp(RUST, refusal / FLASH_MS)
			var numeral_w := numeral_font.get_string_size(str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, NUMERAL_SIZE).x
			_padlock(rect.position + Vector2(PAD + numeral_w + 6.0, NUMERAL_BASE - 12.0), lock)
		_emblem(String(choice.get("emblem", "")), rect.position + Vector2(rect.size.x - PAD - EMBLEM, EMBLEM_TOP),
			mark if chosen else (Color(RUST, 0.7) if locked else UiPalette.DIM))
		var tint := (RUST if locked else INK) if chosen else (Color(RUST, 0.7) if locked else DIM)
		draw_multiline_string(font, rect.position + Vector2(PAD, LABEL_BASE), String(choice.get("label", "")),
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - PAD * 2.0, 12, LABEL_LINES, tint)
		if locked:
			_draw_reason(font, rect, chosen)
		else:
			draw_string(font, rect.position + Vector2(PAD, CONSEQUENCE_BASE), String(choice.get("consequence", "")),
				HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - PAD * 2.0, 12, Color(DIM, 0.95) if chosen else FAINT)
		if chosen and not locked:
			# The pick says what ENTER does to it, where the locked door says
			# it will not.
			var footer := "%s commit" % InputGlyphs.key("ENTER")
			var width := font.get_string_size(footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(font, Vector2(rect.end.x - PAD - width, rect.end.y - FOOTER_INSET).floor(), footer,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(AMBER, 0.75))
		if chosen:
			# A notch under the lifted card pointing at the detail below.
			var mid := floorf(rect.position.x + rect.size.x / 2.0)
			var y := rect.end.y + 3.0
			for row in 3:
				draw_rect(Rect2(mid - 4.0 + row, y + row, 9.0 - row * 2.0, 1.0), RUST if locked else UiPalette.FOCUS)


## The locked door's reason under its label, and its footer: "ENTER locked"
## in the faint ink, a line struck through it.
func _draw_reason(font: Font, rect: Rect2, chosen: bool) -> void:
	var note := String(panel.get("locked_note")) if "locked_note" in panel else ""
	draw_rect(Rect2(rect.position.x + PAD, rect.position.y + RULE_Y, rect.size.x - PAD * 2.0, 1.0),
		Color(RUST, 0.45 if chosen else 0.3))
	if not note.is_empty():
		draw_multiline_string(font, rect.position + Vector2(PAD, NOTE_BASE), note,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - PAD * 2.0, 12, NOTE_LINES,
			Color(RUST, 0.9 if chosen else 0.6))
	var footer := "%s locked" % InputGlyphs.key("ENTER")
	var width := font.get_string_size(footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var base := Vector2(rect.end.x - PAD - width, rect.end.y - FOOTER_INSET).floor()
	draw_string(font, base, footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FAINT)
	draw_rect(Rect2(base.x - 1.0, base.y - 4.0, width + 2.0, 1.0), FAINT)


## The door's emblem, tinted: its cell in the emblem sheet.
func _emblem(name: String, at: Vector2, tint: Color) -> void:
	var index := EMBLEM_ORDER.find(name)
	if _emblems == null or index < 0:
		return
	draw_texture_rect_region(_emblems, Rect2(at.floor(), Vector2(EMBLEM, EMBLEM)),
		Rect2(index * EMBLEM, 0.0, EMBLEM, EMBLEM), tint)


## Milliseconds since the player pressed ENTER at the locked door (large if
## never).
func _refusal_ms() -> float:
	if panel == null or not "refused_msec" in panel:
		return INF
	return float(Time.get_ticks_msec() - int(panel.refused_msec))


func _shake(ms: float) -> float:
	var step := int(ms / SHAKE_STEP_MS)
	if ms < 0.0 or step >= SHAKE.size():
		return 0.0
	return float(SHAKE[step])


## A 1-px diagonal hatch, every third pixel, rust at a quarter.
func _make_hatch() -> ImageTexture:
	var img := Image.create(3, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for p in [Vector2i(0, 0), Vector2i(1, 2), Vector2i(2, 1)]:
		img.set_pixelv(p, Color(RUST, 0.25))
	return ImageTexture.create_from_image(img)


## A small padlock: shackle over a body with a keyhole.
func _padlock(at: Vector2, color: Color) -> void:
	at = at.floor()
	draw_rect(Rect2(at + Vector2(1, 5), Vector2(9, 7)), color)
	draw_rect(Rect2(at + Vector2(2, 1), Vector2(1, 5)), color)
	draw_rect(Rect2(at + Vector2(8, 1), Vector2(1, 5)), color)
	draw_rect(Rect2(at + Vector2(2, 0), Vector2(7, 1)), color)
	draw_rect(Rect2(at + Vector2(5, 7), Vector2(1, 3)), Color(0.06, 0.04, 0.03))
