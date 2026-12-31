shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// A thin streak of light left behind by speed, fading out at both ends and over its life.
#include "style.gdshaderinc"

void fragment() {
	float ends = UV.y * (1.0 - UV.y) * 4.0;
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = style_light.rgb * 0.8 * COLOR.a * ends * across;
}
