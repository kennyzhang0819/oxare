shader_type spatial;

// A strip of one of the style's lights.
#include "style.gdshaderinc"

uniform int light : hint_enum("Light", "Loose", "Launch", "Danger") = 0;
uniform float energy = 1.0;

void fragment() {
	ALBEDO = light_of(light);
	EMISSION = light_of(light) * energy * style_glow;
	ROUGHNESS = 0.4;
}
