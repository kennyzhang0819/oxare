shader_type spatial;

// A platform's side wall in bands, alike either way up: black along the middle, a line of light either side of it, and the
// lip. UV.y runs from the wall's foot to its head.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

void fragment() {
	float d = abs(UV.y - 0.5);
	float w = fwidth(UV.y);
	float core = band(d, -1.0, style_edge.x, w);
	float glow = band(d, style_edge.x, style_edge.y, w);
	ALBEDO = (style_recess.rgb * core + style_light.rgb * glow + style_grey.rgb * band(d, style_edge.y, style_edge.z, w) + style_rim.rgb * band(d, style_edge.z, 1.0, w)) * mix(1.0, 0.8, style_wet * (1.0 - glow));
	EMISSION = style_light.rgb * (glow + core * style_edge.w) * style_glow;
	ROUGHNESS = wet(0.5);
}
