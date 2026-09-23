shader_type canvas_item;

// A room arriving out of the dark in ordered dither rather than a smooth
// fade: the black breaks up in a 4x4 Bayer pattern, cell by cell, the way
// pixel art dissolves. `progress` runs 0 (all dark) to 1 (all room); `cell`
// is the dither cell in the rect's own pixels (world pixels here).

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float cell = 2.0;
uniform vec2 rect_size = vec2(640.0, 360.0);

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	ivec2 c = ivec2(floor(UV * rect_size / cell));
	int i = (c.x % 4) + (c.y % 4) * 4;
	float threshold = (BAYER[i] + 0.5) / 16.0;
	if (threshold < progress) {
		COLOR.a = 0.0;
	}
}
