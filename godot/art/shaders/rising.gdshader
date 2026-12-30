shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

// Rings of light rising off a jump pad, thinning as they go. UV.x counts them, a third of the way apart.
#include "style.gdshaderinc"

uniform float height = 0.75;
uniform float alpha : hint_range(0.0, 1.0) = 0.85;

varying float up;

void vertex() {
	up = fract(TIME * 0.45 + UV.x / 3.0);
	VERTEX.y += up * height;
	VERTEX.xz *= 1.0 - 0.18 * up;
}

void fragment() {
	ALBEDO = style_light.rgb * mix(1.0, style_glow, 0.35);
	ALPHA = alpha * smoothstep(0.0, 0.12, up) * (1.0 - up) * (1.0 - up);
}
