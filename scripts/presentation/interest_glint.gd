extends Node2D

## Where something in the room can still be done.
##
## The whole room used to be on screen, every console and person in view.
## At the close camera most of them are off the edge, and a player cannot
## ask about a door they never saw. A small glint over each live
## interaction says "here": a dot with a slow twinkle, amber where acting
## costs the shift time, pale cyan where reading is free, a dim grey dot
## where something must come first. Spent things go dark. The bracket takes
## over when the player is close, so the glint steps aside for it.
##
## Drawn on the art's texel grid (half a world pixel), above the light map
## and the signs: it is a signal, and a signal in a dark room should not need
## a lamp to be seen. At rest a small diamond; at the twinkle's peak its four
## points reach out and the diagonals catch.

enum Kind { NONE, COMMIT, FREE, LOCKED }

const COLORS := {
	Kind.COMMIT: Color(0.95, 0.69, 0.30),
	Kind.FREE: Color(0.72, 0.94, 0.96),
	Kind.LOCKED: Color(0.44, 0.50, 0.58),
}
const CYCLE := 2.6  # seconds between twinkles
const TEXEL := 0.5

var kind: int = Kind.NONE:
	set(value):
		if value == kind:
			return
		kind = value
		visible = kind != Kind.NONE
		queue_redraw()

var _phase := 0.0


func _ready() -> void:
	z_index = 47  # over signs (45) and icons (46): a signal must not hide behind one
	visible = kind != Kind.NONE
	# Deterministic per position, so neighbouring glints never twinkle in step.
	_phase = fposmod(position.x * 0.071 + position.y * 0.113, CYCLE)


func _process(_delta: float) -> void:
	if kind == Kind.COMMIT or kind == Kind.FREE:
		queue_redraw()


func _draw() -> void:
	if kind == Kind.NONE:
		return
	var color: Color = COLORS[kind]
	if kind == Kind.LOCKED:
		_diamond(Color(color, 0.55))
		return
	var t := fposmod(Time.get_ticks_msec() / 1000.0 + _phase, CYCLE) / CYCLE
	var flare := maxf(0.0, 1.0 - absf(t - 0.5) * 5.0)
	_diamond(Color(color, 0.6 + 0.4 * flare))
	if flare <= 0.15:
		return
	var reach := 4 if flare > 0.7 else (3 if flare > 0.4 else 2)
	for step in range(2, reach + 1):
		var fade := Color(color, flare * (0.9 - 0.18 * float(step - 2)))
		for arm in [Vector2i(step, 0), Vector2i(-step, 0), Vector2i(0, step), Vector2i(0, -step)]:
			_texel(arm, fade)
	if flare > 0.6:
		var glow := Color(color, flare * 0.35)
		for corner in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			_texel(corner, glow)


## The resting shape: a centre texel and its four neighbours.
func _diamond(color: Color) -> void:
	for cell in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_texel(cell, color)


## One texel; the centre texel sits on the node's origin.
func _texel(cell: Vector2i, color: Color) -> void:
	draw_rect(Rect2(Vector2(cell) * TEXEL, Vector2(TEXEL, TEXEL)), color)
