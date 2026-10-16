class_name UiDraw
extends RefCounted

## The interface's shapes, drawn pixel-exact (studio review, BUG-02).
##
## Every edge here is a FILLED rect on whole canvas pixels. An unfilled
## draw_rect strokes its outline centred on the rect's edge, half a pixel
## either side: on a keycap whose x came out of a centring sum that was half
## a pixel of two colours - a grey band where the edge should be, and a lip
## that measured one and a half pixels. So origins are floored, sizes
## rounded, and nothing is stroked.

const ARROWS := ["LEFT", "RIGHT", "UP", "DOWN"]
## A keycap: the face (its height is the rect's), a lip of LIP px under it.
const LIP := 2.0
const CAP_FACE := Color(0.09, 0.11, 0.15)
const CAP_EDGE := Color(0.40, 0.46, 0.55)
const CAP_HIGHLIGHT := Color(0.58, 0.64, 0.72)
const CAP_LIP := Color(0.02, 0.03, 0.05)
const CAP_INK := Color(0.88, 0.90, 0.93)


## A one-pixel frame just inside `rect`, from four filled rects.
static func frame(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var r := Rect2(rect.position.floor(), rect.size.round())
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), color)
	canvas.draw_rect(Rect2(r.position.x, r.end.y - 1.0, r.size.x, 1), color)
	if r.size.y > 2.0:
		canvas.draw_rect(Rect2(r.position.x, r.position.y + 1.0, 1, r.size.y - 2.0), color)
		canvas.draw_rect(Rect2(r.end.x - 1.0, r.position.y + 1.0, 1, r.size.y - 2.0), color)


## A keycap whose face is `rect` (floored to the pixel): the lip, LIP px of
## dark under the face; the face with its one-pixel edge; a one-pixel
## highlight along the face's top; the key's name - or, for an arrow key, a
## drawn arrow - centred on it. Pressed, the face sits a pixel lower on a
## lip a pixel thinner. `alpha` fades the whole cap (the HUD's strip).
static func draw_keycap(canvas: CanvasItem, rect: Rect2, label: String, tint: Color = CAP_INK,
		pressed: bool = false, font: Font = null, font_size: int = 12, alpha: float = 1.0) -> void:
	var at := rect.position.floor()
	var size := rect.size.round()
	var drop := 1.0 if pressed else 0.0
	canvas.draw_rect(Rect2(at.x, at.y + drop, size.x, size.y + LIP - drop), _fade(CAP_LIP, alpha))
	var face := Rect2(at.x, at.y + drop, size.x, size.y)
	canvas.draw_rect(face, _fade(CAP_EDGE, alpha))
	canvas.draw_rect(face.grow(-1.0), _fade(CAP_FACE, alpha))
	canvas.draw_rect(Rect2(face.position.x + 1.0, face.position.y + 1.0, face.size.x - 2.0, 1), _fade(CAP_HIGHLIGHT, alpha * 0.5))
	if ARROWS.has(label):
		_arrow(canvas, (face.position + face.size / 2.0).floor(), label, _fade(tint, alpha),
			arrow_steps(font_size))
		return
	if label.is_empty():
		return
	if font == null:
		font = ThemeDB.fallback_font
	var baseline := face.position.y + floorf((face.size.y + float(font_size)) / 2.0) - 2.0
	canvas.draw_string(font, Vector2(face.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER,
		face.size.x, font_size, _fade(tint, alpha))


## How many rows a drawn arrow has on a cap for words at `font_size`: three
## at the hints' 12 px, growing with the words (the TEXT SIZE setting) so the
## arrow keeps its share of a taller cap - four at 15, five at 18.
static func arrow_steps(font_size: int) -> int:
	return maxi(3, roundi(3.0 * float(font_size) / 12.0))


## A pixel arrow of `steps` rows, pointing LEFT, RIGHT, UP or DOWN, around
## `center` - the keycaps' arrow, for a mark the face has no glyph for (the
## board's ▲: Forge Pixel draws ▼ and ▸ only).
static func arrow(canvas: CanvasItem, center: Vector2, key: String, color: Color, steps: int = 3) -> void:
	_arrow(canvas, center.floor(), key, color, steps)


## A pixel arrow of `steps` rows pointing the key's way, its middle row on
## the cap's centre.
static func _arrow(canvas: CanvasItem, center: Vector2, key: String, color: Color, steps: int = 3) -> void:
	var back := steps / 2
	for step in steps:
		var reach := steps - 1 - step
		var bar := Rect2()
		match key:
			"RIGHT":
				bar = Rect2(center + Vector2(step - back, -reach), Vector2(1, reach * 2 + 1))
			"LEFT":
				bar = Rect2(center + Vector2(back - step, -reach), Vector2(1, reach * 2 + 1))
			"UP":
				bar = Rect2(center + Vector2(-reach, back - step), Vector2(reach * 2 + 1, 1))
			"DOWN":
				bar = Rect2(center + Vector2(-reach, step - back), Vector2(reach * 2 + 1, 1))
		canvas.draw_rect(bar, color)


static func _fade(color: Color, alpha: float) -> Color:
	return Color(color, color.a * alpha)
