shader_type spatial;

// Bars of light that flare up one after another, the way a speed pad shoots, and all together when it does. UV.x says how
// far along each is, from 0 to 1.
#include "style.gdshaderinc"

uniform float pace = 1.5;
instance uniform float flash = 0.0;

void fragment() {
	float since = fract(TIME * pace - UV.x * 0.9);
	float lit = max(0.16 + exp(-since * 4.5), 2.2 * flash);
	ALBEDO = mix(metal(3.0), style_light.rgb, clamp(lit, 0.0, 1.0));
	EMISSION = style_light.rgb * style_glow * lit;
	ROUGHNESS = 0.4;
}
