shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// A flash of light spreading over the deck.
#include "style.gdshaderinc"

instance uniform float strength = 1.0;

void fragment() {
	ALBEDO = style_light.rgb * strength;
}
