extends Control

## The four doors, all in view.
##
## The decision used to be a carousel of one: a player saw a single option at
## a time and learned there was a locked door only by scrolling onto it. Now
## every option stands in a row as a card - numbered, the gated one
## rust-coloured with a padlock - and the labels beneath read out the pick in
## full. final_choice.gd keeps the choices, the index and the commit; this
## layer only paints.
##
## The locked card carries its own reason (studio review, BUG-02): under its
## label, the line that says why, and in its footer "ENTER locked", struck
## through. Pressing ENTER at it shakes the card two pixels three times and
## flashes the padlock: the refusal is felt.
##
## Each card reads the same way (studio review, UI-01; round 2, R2-09), on
## rows every card shares: its numeral large in the wide face with its emblem
## at the right (assets/ui/choice_emblems.png - the log sealed to go up, the
## countersign's stamp, the ring's switch, the archive's drives), the door in
## up to two lines, a one-pixel FAINT rule at one height in every card, then
## what it costs (DIM) or, on the locked door, why not (INK), and a footer.
## Focus is a FOCUS ring two pixels outside the card and the FOCUS marker on
## its left edge; rust and the hatch say "locked" and nothing else, and the
## hatch never runs behind words.

const INK := UiPalette.INK
const DIM := UiPalette.DIM
const FAINT := UiPalette.FAINT
const AMBER := UiPalette.COST
const RUST := UiPalette.DANGER
const FLASH := Color(1.0, 0.86, 0.74)
const CARD_FILL := Color(0.035, 0.05, 0.08)
const PICK_FILL := Color(0.10, 0.12, 0.16)
const LOCK_FILL := Color(0.10, 0.06, 0.05)
const EDGE := Color(0.22, 0.27, 0.35)

const ROW_TOP := 100.0
## The row's lowest bottom edge: a card grows, all four together, to here.
## Full cards (two label lines, three note lines, the footer) land on it.
const ROW_BOTTOM_MAX := 242.0
const GAP := 8.0
const MARGIN := 16.0
const PAD := 8.0
## The focus ring: RING_GAP px clear of the card frame, one pixel wide.
const RING_GAP := 2.0
## From the card's top: the numeral's baseline, the emblem's top, the label's
## first baseline; the rule sits RULE_GAP under the lowest label of the row
## and what follows it RULE_GAP under the rule; the footer's words end
## FOOTER_INSET above the card's bottom edge.
const NUMERAL_BASE := 26.0
const NUMERAL_SIZE := 24
const EMBLEM_TOP := 7.0
const EMBLEM := 16.0
const EMBLEM_ORDER := ["envelope", "stamp", "switch", "drive"]
const LABEL_BASE := 46.0
const LABEL_LINES := 2
const NOTE_LINES := 3
## One label or note line. Chinese and Japanese take 14 (the glyph plus the
## fallback's pixel of air above and below), so two label lines are 28 and
## three note lines are 42. Latin keeps the face's own pitch and still
## rounds to the same line count.
const LINE := 14.0
const RULE_GAP := 6.0
const FOOTER_GAP := 4.0
const FOOTER_INSET := 6.0
## Text rects the hatch stays out of, padded this much.
const MASK_PAD := 2.0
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


## Where each card stands for `choices` across `total_w` px, in this canvas's
## coordinates: _draw paints these and final_choice.card_at hits these, so a
## click lands on exactly the card that is drawn (QA, 21/10).
static func card_rects(font: Font, choices: Array, note: String, total_w: float) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if choices.is_empty():
		return rects
	var card_w := card_width(choices.size(), total_w)
	var rows := card_rows(font, choices, note, card_w)
	for i in choices.size():
		rects.append(Rect2(MARGIN + i * (card_w + GAP), ROW_TOP, card_w, float(rows["height"])))
	return rects


## The rows every card shares, from the texts of all of them: the rule's y,
## where what follows it starts (a baseline), and the card height - all in
## whole pixels from the card's top.
static func card_rows(font: Font, choices: Array, note: String, card_w: float) -> Dictionary:
	var ascent := ceilf(font.get_ascent(12))
	var text_w := card_w - PAD * 2.0
	var label_lines := 1
	var after_lines := 1
	for entry in choices:
		var choice: Dictionary = entry
		label_lines = maxi(label_lines, _lines(font, String(choice.get("label", "")), text_w, LABEL_LINES))
		var after := note if bool(choice.get("locked", false)) else String(choice.get("consequence", ""))
		after_lines = maxi(after_lines, _lines(font, after, text_w, NOTE_LINES))
	var label_top := LABEL_BASE - ascent
	var rule := label_top + label_lines * LINE + RULE_GAP
	var after_top := rule + RULE_GAP
	var footer_top := after_top + after_lines * LINE + FOOTER_GAP
	var height := minf(footer_top + LINE + FOOTER_INSET, ROW_BOTTOM_MAX - ROW_TOP)
	return {"rule": rule, "after_base": after_top + ascent, "height": height}


static func _lines(font: Font, text: String, width: float, most: int) -> int:
	if text.is_empty():
		return 0
	var size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, 12, most)
	return clampi(int(roundf(size.y / LINE)), 1, most)


func _draw() -> void:
	if panel == null or not "choices" in panel:
		return
	var choices: Array = panel.choices
	if choices.is_empty():
		return
	var font := get_theme_default_font()
	var count := choices.size()
	var note := String(panel.get("locked_note")) if "locked_note" in panel else ""
	var rows := card_rows(font, choices, note, card_width(count, size.x))
	var pick := wrapi(int(panel.index), 0, count)
	var refusal := _refusal_ms()
	var rects := card_rects(font, choices, note, size.x)
	for i in count:
		var choice: Dictionary = choices[i]
		var chosen := i == pick
		var locked := bool(choice.get("locked", false))
		var rect := rects[i]
		if locked and chosen:
			rect.position.x += _shake(refusal)
		_draw_card(font, rect, choice, i, chosen, locked, rows, note, refusal)


func _draw_card(font: Font, rect: Rect2, choice: Dictionary, i: int, chosen: bool, locked: bool,
		rows: Dictionary, note: String, refusal: float) -> void:
	var fill := LOCK_FILL if locked else (PICK_FILL if chosen else CARD_FILL)
	draw_rect(rect, fill)
	var text_w := rect.size.x - PAD * 2.0
	var ascent := ceilf(font.get_ascent(12))
	var numeral_font: Font = _wide if _wide != null else font
	var numeral := str(i + 1)
	var numeral_w := numeral_font.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMERAL_SIZE).x
	var label := String(choice.get("label", ""))
	var label_lines := _lines(font, label, text_w, LABEL_LINES)
	var after := note if locked else String(choice.get("consequence", ""))
	var after_lines := _lines(font, after, text_w, NOTE_LINES)
	var after_base: float = rows["after_base"]
	var footer := "%s %s" % [InputGlyphs.key("ENTER"), tr("locked") if locked else tr("commit")]
	var footer_w := font.get_string_size(footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var footer_base := floorf(rect.end.y - FOOTER_INSET - ceilf(font.get_descent(12)))
	var show_footer := chosen
	if locked:
		# The hatch, kept out of every line of words (and the padlock beside
		# the numeral) by MASK_PAD.
		draw_texture_rect(_hatch, rect.grow(-1.0), true)
		var masks: Array[Rect2] = [
			Rect2(rect.position + Vector2(PAD, NUMERAL_BASE - 20.0), Vector2(numeral_w + 18.0, 22.0)),
			Rect2(rect.position + Vector2(PAD, LABEL_BASE - ascent), Vector2(text_w, label_lines * LINE)),
			Rect2(rect.position + Vector2(PAD, after_base - ascent), Vector2(text_w, after_lines * LINE)),
			Rect2(Vector2(rect.end.x - PAD - footer_w, footer_base - ascent), Vector2(footer_w, LINE)),
		]
		for mask in masks:
			draw_rect(mask.grow(MASK_PAD).intersection(rect.grow(-1.0)), fill)
	UiDraw.frame(self, rect, RUST if locked else EDGE)
	if chosen:
		UiDraw.frame(self, rect.grow(RING_GAP + 1.0), UiPalette.FOCUS)
		draw_rect(Rect2(rect.position, Vector2(UiPalette.FOCUS_MARKER, rect.size.y)), UiPalette.FOCUS)
	# The numeral, large, top left - the padlock beside it on the gated door -
	# and the door's emblem at the right.
	var mark := (RUST if locked else UiPalette.FOCUS) if chosen else (RUST if locked else UiPalette.HEAD)
	draw_string(numeral_font, rect.position + Vector2(PAD, NUMERAL_BASE), numeral,
		HORIZONTAL_ALIGNMENT_LEFT, -1, NUMERAL_SIZE, mark)
	if locked:
		var lock := RUST if chosen else Color(RUST, 0.7)
		if chosen and refusal < FLASH_MS:
			lock = FLASH.lerp(RUST, refusal / FLASH_MS)
		_padlock(rect.position + Vector2(PAD + numeral_w + 6.0, NUMERAL_BASE - 12.0), lock)
	_emblem(String(choice.get("emblem", "")), rect.position + Vector2(rect.size.x - PAD - EMBLEM, EMBLEM_TOP),
		mark if chosen else (Color(RUST, 0.7) if locked else UiPalette.DIM))
	var tint := (RUST if locked else INK) if chosen else (RUST if locked else DIM)
	draw_multiline_string(font, rect.position + Vector2(PAD, LABEL_BASE), label,
		HORIZONTAL_ALIGNMENT_LEFT, text_w, 12, LABEL_LINES, tint)
	draw_rect(Rect2(rect.position.x + PAD, rect.position.y + float(rows["rule"]), text_w, 1.0), FAINT)
	if not after.is_empty():
		draw_multiline_string(font, rect.position + Vector2(PAD, after_base), after,
			HORIZONTAL_ALIGNMENT_LEFT, text_w, 12, NOTE_LINES, INK if locked and chosen else DIM)
	if show_footer:
		# The pick says what ENTER does to it; the locked door says it will
		# not, struck through.
		var at := Vector2(rect.end.x - PAD - footer_w, footer_base).floor()
		if locked:
			draw_string(font, at, footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, FAINT)
			draw_rect(Rect2(at.x - 1.0, at.y - 4.0, footer_w + 2.0, 1.0), FAINT)
		else:
			draw_string(font, at, footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AMBER)
	if chosen:
		# A notch under the ring pointing at the detail below.
		var mid := floorf(rect.position.x + rect.size.x / 2.0)
		var y := rect.end.y + RING_GAP + 3.0
		for row in 3:
			draw_rect(Rect2(mid - 4.0 + row, y + row, 9.0 - row * 2.0, 1.0), UiPalette.FOCUS)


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
