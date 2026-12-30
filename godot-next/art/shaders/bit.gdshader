shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A small square of light thrown by a hit, turning as it flies and always facing the eye.
#include "style.gdshaderinc"

uniform int light : hint_enum("Light", "Loose", "Launch", "Danger") = 0;
uniform float energy = 1.2;

void vertex() {
	float a = INSTANCE_CUSTOM.x;
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	face = face * mat4(vec4(cos(a), sin(a), 0.0, 0.0), vec4(-sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * face * mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	ALBEDO = light_of(light) * energy * max(style_glow, 0.8);
}
