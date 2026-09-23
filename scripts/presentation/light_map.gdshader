shader_type canvas_item;

// The room's light map, applied over everything drawn beneath it.
//
// A plain multiply can only darken: a lamp pool could never be brighter than
// the paint under it, and the paint is a night scene - so pools read as
// "slightly less dark" instead of light. The map is stored at 1/gain and
// scaled back up here, so light can lift the paint up to gain times its own
// brightness while the ambient night still darkens it.
//
// The lens vignette lives here too, in screen space: the camera follows the
// player, so the frame's corners - not the room's - are what fall dark.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float gain = 2.0;
// What the frame's corners are multiplied by; 1.0 turns the vignette off.
uniform float vignette_corner = 0.52;
// Where the highlight shoulder begins. Lit past it, a colour rolls off toward
// white instead of clipping: a face in the player's lamp and a lamp pool keep
// their hue. The roll-off scales all three channels by the brightest one, so
// it compresses brightness without bleaching the colour.
uniform float shoulder = 0.8;

void fragment() {
	vec3 light = texture(TEXTURE, UV).rgb * gain;
	vec3 base = texture(screen_texture, SCREEN_UV).rgb;
	// 0 at the centre of the frame, 1 in its corners, at the frame's aspect.
	float reach = length((SCREEN_UV - 0.5) * vec2(1.0, 0.5625)) / length(vec2(0.5, 0.28125));
	float lens = mix(1.0, vignette_corner, smoothstep(0.42, 1.0, reach));
	vec3 lit = base * light * lens;
	float peak = max(lit.r, max(lit.g, lit.b));
	if (peak > shoulder) {
		float room = 1.0 - shoulder;
		float over = peak - shoulder;
		lit *= (shoulder + over / (1.0 + over / room)) / peak;
	}
	COLOR = vec4(lit, 1.0);
}
