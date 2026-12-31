shader_type spatial;

// A line of light.
#include "style.gdshaderinc"

uniform float energy = 1.0;
instance uniform int hue = 0;

void fragment() {
	ALBEDO = light_of(hue);
	EMISSION = light_of(hue) * energy * style_glow;
	ROUGHNESS = 0.4;
}
