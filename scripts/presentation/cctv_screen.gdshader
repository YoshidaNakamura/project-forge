shader_type canvas_item;

// The surveillance station's live feed. The monitor (tools/build_signs_hd.py)
// holds a still; this makes it a feed: a brighter scan band rolling down the
// picture every few seconds, a faint line-by-line shimmer, and the REC dot in
// the corner blinking at a second on, a second off. Only inside the picture -
// the bezel and the stand are steel - and all on the texture's own texels, so
// it stays pixel art.

uniform vec2 texels = vec2(64.0, 48.0);
uniform vec4 screen_rect = vec4(4.0, 4.0, 56.0, 32.0); // x, y, w, h in texels
uniform float roll_period = 3.2;
uniform vec4 rec_rect = vec4(5.0, 6.0, 2.0, 2.0); // x, y, w, h in texels

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

bool inside(vec2 texel, vec4 r) {
	return texel.x >= r.x && texel.x < r.x + r.z && texel.y >= r.y && texel.y < r.y + r.w;
}

void fragment() {
	vec2 texel = floor(UV * texels);
	vec4 c = COLOR; // the still, already modulated
	if (inside(texel, screen_rect)) {
		float t = TIME;
		// The scan band: a few rows brighter, travelling down the picture.
		float row = texel.y - screen_rect.y;
		float band_row = mod(t / roll_period, 1.0) * (screen_rect.w + 12.0) - 6.0;
		float d = abs(row - band_row);
		c.rgb *= 1.0 + 0.22 * max(0.0, 1.0 - d / 3.0);
		// Each row flickers a little on its own, re-rolled ten times a second.
		float flick = hash(vec2(texel.y, floor(t * 10.0)));
		c.rgb *= 0.95 + 0.07 * flick;
		// REC: on for a second, off for a second.
		if (inside(texel, rec_rect) && mod(t, 2.0) >= 1.0) {
			c.rgb = vec3(0.1, 0.12, 0.16);
		}
	}
	COLOR = c;
}
