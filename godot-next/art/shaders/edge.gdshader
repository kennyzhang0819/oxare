shader_type spatial;

// A platform's side wall, alike either way up: a white lip, a grey line, a cyan light line and the dark recess in the
// middle. UV.y runs from the wall's foot to its head.
#include "bands.gdshaderinc"

uniform vec3 lip : source_color;
uniform vec3 line : source_color;
uniform vec3 light : source_color;
uniform vec3 recess : source_color;
uniform float energy = 1.0;

void fragment() {
	float d = abs(UV.y - 0.5);
	float w = fwidth(UV.y);
	float glow = band(d, 0.12, 0.17, w);
	ALBEDO = recess * band(d, -1.0, 0.12, w) + light * glow + line * band(d, 0.17, 0.22, w) + lip * band(d, 0.22, 1.0, w);
	EMISSION = light * glow * energy;
	ROUGHNESS = 0.5;
}
