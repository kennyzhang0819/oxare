shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The light falling from a lamp, a cone that thins out toward the ground and at its edges. UV.y runs down it.
#include "style.gdshaderinc"

instance uniform float reach = 0.0;

void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = style_light.rgb * 0.34 * reach * face * face * (1.0 - UV.y) * (1.0 - UV.y);
}
