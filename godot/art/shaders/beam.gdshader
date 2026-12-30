shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The goal's light: even for its lower half, then thinning quickly, brightest where it is seen square on, with faint
// bands climbing it.
#include "style.gdshaderinc"

uniform float energy = 1.0;
uniform float height = 20.0;

varying float up;

void vertex() {
	up = VERTEX.y / height;
}

void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW));
	float fade = pow(1.0 - max(up * 2.0 - 1.0, 0.0), 3.0);
	float climb = 0.85 + 0.15 * sin((up * height * 1.2 - TIME * 3.0) * 2.0);
	ALBEDO = mix(style_light.rgb, vec3(1.0), 0.25 + face * 0.45) * (0.06 + 0.3 * face * sqrt(face)) * fade * climb * energy;
}
