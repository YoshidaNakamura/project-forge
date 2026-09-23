shader_type canvas_item;

// A glint across the wordmark every few seconds: a slanted band in two steps
// moving over the letters on the interface's own pixel grid (the 640x360
// canvas, whatever the window's scale) so it stays pixel art. The letters are
// near-white, so the glint is the game's amber rather than more white; each
// pixel takes it by its own brightness - the letters catch it, their dark
// shadow does not.

uniform float period = 7.0;
uniform float sweep = 0.9; // seconds the band takes to cross the screen
uniform vec2 canvas = vec2(640.0, 360.0);

void fragment() {
	vec2 cell = floor(SCREEN_UV * canvas);
	float travel = mod(TIME, period) / sweep;          // 0..1 while sweeping
	float head = mix(-120.0, canvas.x + 120.0, travel);
	float d = abs(cell.x + cell.y * 0.6 - head);
	float band = (d < 2.0 ? 0.55 : 0.0) + (d < 6.0 ? 0.22 : 0.0);
	float light = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.8, 0.46), band * light);
}
