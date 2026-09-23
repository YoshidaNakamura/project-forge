extends Node2D

## A scuff of deck dust where a boot lands.
##
## Five specks kicked out from the heel and gone in a third of a second, on
## the art's texel grid (half a world pixel). Under the light map like the
## floor they come off, so they only show inside a pool of light - the
## player's own lamp, mostly.

const COLOR := Color(0.64, 0.68, 0.74)
const DURATION := 0.34
const TEXEL := 0.5

var _t := 0.0


func _ready() -> void:
	z_index = 1


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / DURATION
	var spread := 1.0 + 4.0 * (1.0 - pow(1.0 - k, 2.0))
	var tint := Color(COLOR, 0.55 * (1.0 - k))
	for speck in [Vector2(-spread, 0.0), Vector2(spread, -0.5), Vector2(0.0, -spread * 0.5),
			Vector2(-spread * 0.6, -spread * 0.4), Vector2(spread * 0.7, 0.5)]:
		var cell: Vector2 = (speck / TEXEL).floor() * TEXEL
		draw_rect(Rect2(cell, Vector2(TEXEL, TEXEL)), tint)
