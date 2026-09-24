shader_type canvas_item;

#include "res://scripts/presentation/pixel_dither.gdshaderinc"

// A cover that breaks up in ordered dither rather than a smooth fade, the way
// pixel art dissolves. `progress` runs 0 (all covered) to 1 (all clear);
// `cell` is the dither cell in the rect's own pixels - one world pixel, the
// room's grid (studio review, TECH-01). The order is the house Bayer matrix
// mixed with the distance from `focus` (a point in the rect's UV: the player
// for a room arriving, the middle for a card), so the dissolve opens out from
// where the eye already is.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float cell = 1.0;
uniform vec2 rect_size = vec2(640.0, 360.0);
uniform vec2 focus = vec2(0.5, 0.5);
// How much the distance from the focus leads the order (0: the dither alone).
uniform float spread = 0.6;

void fragment() {
	vec2 c = floor(UV * rect_size / cell);
	float ramp = clamp(length((UV - focus) * vec2(rect_size.x / rect_size.y, 1.0)) / 1.1, 0.0, 1.0);
	if (mix(bayer4(c), ramp, spread) < progress) {
		COLOR.a = 0.0;
	}
}
