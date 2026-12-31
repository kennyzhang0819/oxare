shader_type spatial;
render_mode unshaded, depth_prepass_alpha, shadows_disabled;

// An echo: only light, brightest along its outline, with slow bands of it rising.
#include "res://art/shaders/style.gdshaderinc"

varying float high;

void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float bands = 0.5 + 0.5 * sin(high * 26.0 - TIME * 2.6);
	ALBEDO = mix(style_aqua.rgb, style_white.rgb, 0.35 + 0.65 * edge * edge);
	ALPHA = clamp(0.2 + 0.7 * edge * edge + 0.1 * bands, 0.0, 1.0);
}
