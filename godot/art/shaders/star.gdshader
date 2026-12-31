shader_type spatial;

// Light to collect, with just enough shade on its facets to see it turn.
#include "style.gdshaderinc"

void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = style_light.rgb * 0.5;
	EMISSION = style_light.rgb * style_glow * mix(0.22, 1.0, face * face);
	ROUGHNESS = 0.3;
}
