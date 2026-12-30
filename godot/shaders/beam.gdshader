shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The goal's light: even for its lower half, then thinning quickly, and brightest where it is seen square on. It is
// added to what is behind it as the eye sees it, so it glows over the pale sky and hardly veils the dark disc.
#include "srgb.gdshaderinc"

uniform float height;
uniform sampler2D behind : hint_screen_texture, filter_nearest;

varying float up;

void vertex() {
	up = VERTEX.y / height - 0.5;
}

void fragment() {
	float rim = abs(dot(normalize(NORMAL), VIEW));
	float a = pow(1.0 - max(up, 0.0), 3.0) * (0.035 + 0.2 * pow(rim, 1.5));
	vec3 glow = to_srgb(mix(vec3(0.18, 0.85, 1.0), vec3(0.8, 1.0, 1.0), rim * 0.6) * a) * a;
	vec3 back = clamp(textureLod(behind, SCREEN_UV, 0.0).rgb, 0.0, 1.0);
	ALBEDO = to_linear(to_srgb(back) + glow) - back;
}
