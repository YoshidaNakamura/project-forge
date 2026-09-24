// The house dither: a 4x4 Bayer matrix. Callers pass a cell on the grid the
// effect lives on - the room's world pixels for light and glows - so the
// pattern is fixed to the world and never crawls when the camera moves.
// Returns a threshold in (0, 1).

const float BAYER4[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

float bayer4(vec2 cell) {
	ivec2 c = ivec2(mod(cell, 4.0));
	return (BAYER4[c.x + c.y * 4] + 0.5) / 16.0;
}
