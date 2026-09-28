shader_type canvas_item;

// The hero layer at the room's density (round 3 polish; see hero_lod.gd).
// At the follow zoom a hero texel is two screen pixels, on the grid with the
// room, and this draws the sprite as it is. At the establishing zoom a hero
// texel would be one screen pixel - twice as fine as the room - so `coarse`
// draws each 2x2 block of SCREEN pixels (the room's world pixel) as one:
// the four texels under the block are read, fewer than two opaque leaves it
// clear, otherwise it takes the opaque texel nearest their mean colour, so
// an outline or a highlight survives where it is the block's own colour.
// The blocks are found from the screen, not the texture, so a sprite placed
// on a half world pixel still lands on the room's grid. Texels are read by
// index, inline: a sprite a quarter of a world pixel off the grid puts a
// pixel's centre on a texel edge, where a filtered read would round four
// ways (and TEXTURE passed into a helper function read wrong on the
// Compatibility renderer). The fragment's own COLOR comes in already
// multiplied by the texture at UV, so the block's texel takes the vertex
// colour (modulate) from the vertex stage instead.

uniform bool coarse = false;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	if (coarse) {
		vec2 at = FRAGCOORD.xy;
		vec2 block = floor(at / 2.0) * 2.0;
		vec2 step_x = dFdx(UV);
		vec2 step_y = dFdy(UV);
		// The UV at the centre of the block's first pixel; its neighbours
		// are one screen pixel - one hero texel - on.
		vec2 base = UV - step_x * (at.x - block.x - 0.5) - step_y * (at.y - block.y - 0.5);
		vec2 size = vec2(textureSize(TEXTURE, 0));
		ivec2 last = ivec2(size) - ivec2(1);
		ivec2 ia = clamp(ivec2(floor(base * size + 0.01)), ivec2(0), last);
		ivec2 ib = clamp(ivec2(floor((base + step_x) * size + 0.01)), ivec2(0), last);
		ivec2 ic = clamp(ivec2(floor((base + step_y) * size + 0.01)), ivec2(0), last);
		ivec2 id = clamp(ivec2(floor((base + step_x + step_y) * size + 0.01)), ivec2(0), last);
		vec4 a = texelFetch(TEXTURE, ia, 0);
		vec4 b = texelFetch(TEXTURE, ib, 0);
		vec4 c = texelFetch(TEXTURE, ic, 0);
		vec4 d = texelFetch(TEXTURE, id, 0);
		float n = step(0.5, a.a) + step(0.5, b.a) + step(0.5, c.a) + step(0.5, d.a);
		vec3 mean = (a.rgb * step(0.5, a.a) + b.rgb * step(0.5, b.a) + c.rgb * step(0.5, c.a)
			+ d.rgb * step(0.5, d.a)) / max(n, 1.0);
		vec4 best = vec4(0.0);
		float gap = 1e9;
		if (a.a > 0.5 && distance(a.rgb, mean) < gap) { gap = distance(a.rgb, mean); best = a; }
		if (b.a > 0.5 && distance(b.rgb, mean) < gap) { gap = distance(b.rgb, mean); best = b; }
		if (c.a > 0.5 && distance(c.rgb, mean) < gap) { gap = distance(c.rgb, mean); best = c; }
		if (d.a > 0.5 && distance(d.rgb, mean) < gap) { gap = distance(d.rgb, mean); best = d; }
		COLOR = (n < 1.5 ? vec4(0.0) : best) * tint;
	}
}
