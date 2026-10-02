extends Node2D

## A ring off the thing the player just committed to.
##
## Committing is the game's one irreversible verb - the shift moves forward -
## and until now the room did not answer it; only a sound and a counter did.
## Two amber rings run out from the object and fade, drawn on the art's own
## texel grid (half a world pixel per dot, the painted rooms' density) so
## they read as part of the room, not a vector overlay laid on top of it.
## Above the light map, like every other source of light. The rings are the
## cost's amber - UiPalette's, the one the gauge and the commit key wear.

const COLOR := UiPalette.COST
const DURATION := 0.7
const REACH := 30.0
const TEXEL := 0.5

var _t := 0.0


func _ready() -> void:
	z_index = 46


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / DURATION
	var eased := 1.0 - pow(1.0 - k, 3.0)
	_ring(lerpf(5.0, REACH, eased), Color(COLOR, 0.9 * (1.0 - k)))
	_ring(lerpf(3.0, REACH * 0.6, eased), Color(COLOR, 0.45 * (1.0 - k)))


## A circle rasterised onto whole texels: every texel the true circle passes
## through, once.
func _ring(radius: float, color: Color) -> void:
	var seen := {}
	var r := radius / TEXEL
	var steps := maxi(12, int(TAU * r * 1.5))
	for i in steps:
		var angle := TAU * float(i) / float(steps)
		var cell := Vector2i(roundi(cos(angle) * r), roundi(sin(angle) * r))
		if seen.has(cell):
			continue
		seen[cell] = true
		draw_rect(Rect2(Vector2(cell) * TEXEL, Vector2(TEXEL, TEXEL)), color)
