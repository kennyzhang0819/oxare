shader_type spatial;

// A line of light.
#include "style.gdshaderinc"

uniform float energy = 1.0;

void fragment() {
	ALBEDO = style_light.rgb;
	EMISSION = style_light.rgb * energy * style_glow;
	ROUGHNESS = 0.4;
}
