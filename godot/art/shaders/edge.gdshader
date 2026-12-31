shader_type spatial;

// Between a platform's two plates: a black core with a line of light along its middle, and that light fading out along
// the undersides of the plates. UV.y runs up the core from 0 to 1, and from there out from 2 to 1 under a plate.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

void fragment() {
	float under = clamp(UV.y - 1.0, 0.0, 1.0);
	float d = abs(UV.y - 0.5);
	float line = band(d, -1.0, style_edge.x, fwidth(UV.y)) * (1.0 - step(1.0, UV.y));
	float spill = UV.y > 1.0 ? under * under * under * 0.35 : 0.35 * exp(-d * 9.0);
	ALBEDO = style_recess.rgb + style_light.rgb * line * style_awake;
	EMISSION = style_light.rgb * (line * style_glow + spill * style_edge.y) * style_awake;
	ROUGHNESS = 0.6;
}
