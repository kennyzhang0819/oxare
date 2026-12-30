shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

// A soft puff thrown up where the ball lands, facing the eye: the deck's own dust, or in the wet a paler spray.
#include "style.gdshaderinc"

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	mat4 face = mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = mix(style_deck.rgb, vec3(0.8, 0.85, 0.95), 0.25 + 0.45 * style_wet);
	ALPHA = COLOR.a * smoothstep(1.0, 0.0, r) * 0.4;
}
