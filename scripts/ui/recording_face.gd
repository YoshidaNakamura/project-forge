extends Control

## The face of a voice that is not in the room.
##
## Every shift opens on a supervisor's recorded briefing, and the portrait
## slot beside it stood empty - the one speaker without a face read as a
## missing asset. A recording gets the face a recording has: a small scope,
## a blinking REC lamp, and a waveform that moves while the words are coming
## and lies flat once they have. Drawn on the art's pixel grid in the portrait
## frame; the dialogue panel shows it for any speaker whose tag ends
## "recorded".

const SCREEN := Color(0.025, 0.035, 0.05)
const GRID := Color(0.10, 0.14, 0.18)
const WAVE := Color(0.95, 0.72, 0.36)
const WAVE_DIM := Color(0.95, 0.72, 0.36, 0.35)
const REC := Color(0.93, 0.32, 0.28)
const DIM := Color(0.45, 0.52, 0.60)

const BARS := 13
const BAR_W := 3.0
const BAR_GAP := 2.0

## Set by the dialogue panel: true while the line is still being revealed.
var speaking := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, SCREEN)
	# A faint scope grid.
	for x in range(8, int(size.x), 16):
		draw_rect(Rect2(x, 4, 1, size.y - 8), GRID)
	for y in range(8, int(size.y), 16):
		draw_rect(Rect2(4, y, size.x - 8, 1), GRID)
	var t := Time.get_ticks_msec() / 1000.0
	var font := get_theme_default_font()
	# The REC lamp blinks once a second.
	if fmod(t, 1.0) < 0.6:
		draw_rect(Rect2(6, 6, 4, 4), REC)
	draw_string(font, Vector2(13, 12), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, REC if speaking else DIM)
	# The waveform, centred on the scope's middle line.
	var middle := floorf(size.y / 2.0)
	var span := BARS * BAR_W + (BARS - 1) * BAR_GAP
	var left := floorf((size.x - span) / 2.0)
	for i in BARS:
		var height := 1.0
		if speaking:
			# Two incommensurate swings per bar: speech, not a sine.
			var swing := absf(sin(t * (7.0 + i * 0.9) + i * 1.7)) * 0.6 \
				+ absf(sin(t * (3.1 + i * 0.37) + i * 0.8)) * 0.4
			var envelope := 1.0 - absf(float(i) - (BARS - 1) / 2.0) / BARS
			height = roundf(2.0 + 22.0 * swing * envelope)
		var bar := Rect2(left + i * (BAR_W + BAR_GAP), middle - floorf(height / 2.0), BAR_W, maxf(1.0, height))
		draw_rect(bar, WAVE if speaking else WAVE_DIM)
	draw_string(font, Vector2(0, size.y - 6), "AUDIO LOG", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, DIM)
