shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

// A thin streak of light left behind by speed, along y, fading out toward both ends and over its life.
#include "style.gdshaderinc"

uniform float reach = 0.8;

varying float ends;

void vertex() {
	ends = VERTEX.y / reach;
}

void fragment() {
	ALBEDO = style_light.rgb * 0.7 * COLOR.a * (1.0 - ends * ends);
}
