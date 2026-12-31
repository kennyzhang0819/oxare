shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// A speck of light adrift in the air, facing the eye, gone before it is near enough to be in the way.
#include "res://art/shaders/style.gdshaderinc"

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = mix(style_light.rgb, vec3(1.0), 0.5) * 1.3;
	ALPHA = COLOR.a * smoothstep(1.0, 0.1, r) * smoothstep(1.5, 4.0, -VERTEX.z) * 0.75;
}
