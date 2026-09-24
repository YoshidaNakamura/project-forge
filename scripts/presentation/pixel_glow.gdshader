shader_type canvas_item;
render_mode blend_add;

// Light that glows rather than lights - lamp halos and cones, a pool's glow
// on the floor, the alarm's beacons, vent steam, dust motes - drawn on the
// room's own grid (studio review, 2026-09-24). A soft radial texture scaled
// up is a smooth blur on a pixel-art room; here every world pixel takes the
// texture's value at that pixel's centre, and the glow's strength is cut
// into `steps` flat rings with hard edges between them. Only the outermost
// edge softens, into a plain 50% checker a step deep - the lead artist's
// call: hard rings alone read as badges and bubbles where glows overlap, a
// full dither ramp as static. The sprite's corners snap to whole world
// pixels too, so a one-texel mote covers exactly one world pixel. Additive,
// like the halos it replaces.

uniform float steps = 3.0;
// How deep the checkered fringe outside the first ring reaches, in steps.
uniform float dither_width = 0.35;

varying vec2 world_pos;
varying vec4 tint;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vec2 snapped = floor(world + 0.5);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(snapped, 0.0, 1.0)).xy;
	world_pos = snapped;
	tint = COLOR;
}

void fragment() {
	vec2 cell = floor(world_pos);
	// UV per world pixel, from the screen derivatives (the sprites never
	// rotate), to read the texture at this world pixel's centre.
	float wx = dFdx(world_pos.x);
	float wy = dFdy(world_pos.y);
	vec2 per_world = vec2(abs(wx) > 1e-6 ? dFdx(UV.x) / wx : 0.0, abs(wy) > 1e-6 ? dFdy(UV.y) / wy : 0.0);
	vec2 uv = clamp(UV + (cell + 0.5 - world_pos) * per_world, vec2(0.0), vec2(1.0));
	vec4 texel = texture(TEXTURE, uv);
	float level = texel.a * steps;
	float stepped = floor(level);
	if (stepped < 1.0 && level > 1.0 - dither_width && mod(cell.x + cell.y, 2.0) < 1.0) {
		stepped = 1.0;
	}
	COLOR = vec4(texel.rgb * tint.rgb, clamp(stepped / steps, 0.0, 1.0) * tint.a);
}
