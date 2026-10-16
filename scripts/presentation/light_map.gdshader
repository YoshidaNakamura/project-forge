shader_type canvas_item;

#include "res://scripts/presentation/pixel_dither.gdshaderinc"

// The room's light map, applied over everything drawn beneath it.
//
// A plain multiply can only darken: a lamp pool could never be brighter than
// the paint under it, and the paint is a night scene - so pools read as
// "slightly less dark" instead of light. The map is stored at 1/gain and
// scaled back up here, so light can lift the paint up to gain times its own
// brightness while the ambient night still darkens it.
//
// Light is pixel art too (studio review, 2026-09-24): the map is read one
// texel per world pixel, so the light never changes inside a room texel and
// follows the art's grid. The plan also cut the light above the night into
// flat steps with a world-anchored Bayer fringe; the lead artist's A/B found
// the steps drew contour rings across the plates and the fringe read as grit
// on four-pixel texels, so the steps ship off (band_enabled) and stay here
// for comparison.
//
// The lens vignette lives here too, in screen space and smooth: the camera
// follows the player, so the frame's corners - not the room's - fall dark.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float gain = 2.0;
// What the frame's corners are multiplied by; 1.0 turns the vignette off.
uniform float vignette_corner = 0.52;
// Where the highlight shoulder begins. Lit past it, a colour rolls off toward
// white instead of clipping: a face in the player's lamp and a lamp pool keep
// their hue. The roll-off scales all three channels by the brightest one, so
// it compresses brightness without bleaching the colour.
uniform float shoulder = 0.8;
// The map's own grid: one texel per world pixel (the light viewport's size).
uniform vec2 map_texels = vec2(640.0, 360.0);
// Steps per unit of light above the night (the map runs 0..gain), and how
// wide the dithered fringe between two steps is, in steps.
uniform bool band_enabled = false;
uniform float bands = 4.0;
uniform float dither_width = 0.5;
// The night's brightest channel: nothing at or below it is cut.
uniform float ambient_level = 0.37;
// How much cool light the darkest areas keep of their paint: all of it
// wherever the map is at the night or below, none in a pool. It fades out
// between the night and LIFT_FADE times it - wide enough that a texel never
// gets darker as more light reaches it (the lift's slope stays under one).
uniform float shadow_lift = 0.08;
const float LIFT_FADE = 1.5;

void fragment() {
	vec2 cell = floor(UV * map_texels);
	vec3 light = texture(TEXTURE, (cell + 0.5) / map_texels).rgb * gain;
	float level = max(light.r, max(light.g, light.b));
	if (band_enabled && level > ambient_level) {
		float over = level - ambient_level;
		float stepped = floor(over * bands + (bayer4(cell) - 0.5) * dither_width + 0.5) / bands;
		light *= (ambient_level + max(stepped, 0.0)) / level;
	}
	vec3 base = texture(screen_texture, SCREEN_UV).rgb;
	// 0 at the centre of the frame, 1 in its corners, at the frame's aspect.
	float reach = length((SCREEN_UV - 0.5) * vec2(1.0, 0.5625)) / length(vec2(0.5, 0.28125));
	float lens = mix(1.0, vignette_corner, smoothstep(0.55, 1.0, reach));
	vec3 lit = base * light * lens;
	// The darks keep three or four readable values through a cool lift, not
	// a brighter night: the paint's own value, a little, in blue - only below
	// the night's own level (round 4, the night pairs). It used to fade from
	// zero light, so the unlit deck, sitting at the night, kept a quarter of
	// it and its steps rendered a luma or two apart. A pool past LIFT_FADE
	// times the night gets none, as before.
	float lit_level = max(light.r, max(light.g, light.b));
	float below_night = 1.0 - smoothstep(ambient_level, ambient_level * LIFT_FADE, lit_level);
	lit += base * shadow_lift * vec3(0.55, 0.62, 1.0) * below_night * lens;
	float peak = max(lit.r, max(lit.g, lit.b));
	if (peak > shoulder) {
		float room = 1.0 - shoulder;
		float over = peak - shoulder;
		lit *= (shoulder + over / (1.0 + over / room)) / peak;
	}
	COLOR = vec4(lit, 1.0);
}
