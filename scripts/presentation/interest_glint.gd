extends Node2D

## Where something in the room can still be done.
##
## The whole room used to be on screen, every console and person in view.
## At the close camera most of them are off the edge, and a player cannot
## ask about a door they never saw. A small glint over each live
## interaction says "here", in the interface's own colour for what acting
## on it means: amber (COST) where acting costs the shift time, cyan (FREE)
## where reading is free. Something that must come first shows no glint -
## a dim grey cross read as a stray cursor (studio review, R2-06) - and the
## bracket says why when the player is close. Spent things go dark.
##
## Drawn on the art's texel grid (half a world pixel), above the light map
## and the signs: it is a signal, and a signal in a dark room should not need
## a lamp to be seen. It fades in from nothing to a four-point star with a
## bright core and back out, so a still frame between twinkles holds none.

enum Kind { NONE, COMMIT, FREE, LOCKED }

const COLORS := {
	Kind.COMMIT: UiPalette.COST,
	Kind.FREE: UiPalette.FREE,
}
const CYCLE := 2.6  # seconds between twinkles
const TEXEL := 0.5
## The core is the token colour this far toward white.
const CORE_LIFT := 0.6
## The twinkle is drawn on this many steps between dark and full: between two
## of them the picture is the same, so the glint only asks for a redraw when
## its step changes, not on every frame of the sweep.
const STEPS := 32

var kind: int = Kind.NONE:
	set(value):
		if value == kind:
			return
		kind = value
		visible = COLORS.has(kind)
		_lit = _step() if visible else 0.0
		queue_redraw()

var _phase := 0.0
## The twinkle step last drawn, on the steps above.
var _lit := 0.0


func _ready() -> void:
	z_index = 47  # over signs (45) and icons (46): a signal must not hide behind one
	visible = COLORS.has(kind)
	# Deterministic per position, so neighbouring glints never twinkle in step.
	_phase = fposmod(position.x * 0.071 + position.y * 0.113, CYCLE)


func _process(_delta: float) -> void:
	if not COLORS.has(kind):
		return
	var lit := _step()
	if lit == _lit:
		return
	_lit = lit
	queue_redraw()


## How lit the glint is now: 0 to 1 and back over the cycle.
func level() -> float:
	var t := fposmod(Time.get_ticks_msec() / 1000.0 + _phase, CYCLE) / CYCLE
	return 0.5 - 0.5 * cos(TAU * t)


## The level on the drawn steps, 0 while the sweep is still dark: what the
## glint actually paints this frame.
func _step() -> float:
	var lit := level()
	if lit <= 0.02:
		return 0.0
	return roundf(lit * STEPS) / STEPS


func _draw() -> void:
	if not COLORS.has(kind):
		return
	var color: Color = COLORS[kind]
	var lit := _lit
	if lit <= 0.02:
		return
	_texel(Vector2i.ZERO, Color(color.lerp(Color.WHITE, CORE_LIFT), lit))
	var reach := 3 if lit > 0.75 else 2
	for step in range(1, reach + 1):
		var fade := Color(color, lit * (1.0 - 0.3 * float(step - 1)))
		for arm in [Vector2i(step, 0), Vector2i(-step, 0), Vector2i(0, step), Vector2i(0, -step)]:
			_texel(arm, fade)


## One texel; the centre texel sits on the node's origin.
func _texel(cell: Vector2i, color: Color) -> void:
	draw_rect(Rect2(Vector2(cell) * TEXEL, Vector2(TEXEL, TEXEL)), color)
