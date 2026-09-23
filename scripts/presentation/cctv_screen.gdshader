shader_type canvas_item;

// The surveillance station's live feed. The still (tools/build_signs_hd.py)
// is a frame; this makes it a feed: a brighter scan band rolling down it
// every few seconds, a faint line-by-line shimmer, and the REC dot in the
// corner blinking at a second on, a second off. All on the texture's own
// texels, so it stays pixel art.

uniform vec2 texels = vec2(128.0, 72.0);
uniform float roll_period = 3.2;
uniform vec4 rec_rect = vec4(4.0, 2.0, 2.0, 2.0); // x, y, w, h in texels

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 texel = floor(UV * texels);
	vec4 c = COLOR; // the still, already modulated
	float t = TIME;
	// The scan band: a few rows brighter, travelling down.
	float band_row = mod(t / roll_period, 1.0) * (texels.y + 12.0) - 6.0;
	float d = abs(texel.y - band_row);
	c.rgb *= 1.0 + 0.22 * max(0.0, 1.0 - d / 3.0);
	// Each row flickers a little on its own, re-rolled ten times a second.
	float flick = hash(vec2(texel.y, floor(t * 10.0)));
	c.rgb *= 0.95 + 0.07 * flick;
	// REC: on for a second, off for a second.
	bool in_rec = texel.x >= rec_rect.x && texel.x < rec_rect.x + rec_rect.z
		&& texel.y >= rec_rect.y && texel.y < rec_rect.y + rec_rect.w;
	if (in_rec && mod(t, 2.0) >= 1.0) {
		c.rgb = vec3(0.1, 0.12, 0.16);
	}
	COLOR = c;
}
