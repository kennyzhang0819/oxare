shader_type spatial;
render_mode depth_draw_never, specular_schlick_ggx, cull_front;

// A tube seen through its near wall: its far one, drawn first.
#include "style.gdshaderinc"

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = style_glass.rgb;
	ALPHA = clamp(style_glass.a + 0.45 * rim, 0.0, 1.0);
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
}
