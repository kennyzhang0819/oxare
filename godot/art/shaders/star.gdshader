shader_type spatial;

// Light to collect, with just enough shade on its facets to see it turn.
#include "style.gdshaderinc"

instance uniform int hue = 0;

void fragment() {
	float face = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = light_of(hue) * 0.5;
	EMISSION = light_of(hue) * style_glow * mix(0.22, 1.0, face * face);
	ROUGHNESS = 0.3;
}
