shader_type spatial;

// Arrows lit one after another, the way a launcher sends the ball. UV.x counts them from the first.
#include "style.gdshaderinc"

uniform float count = 3.0;
uniform float energy = 1.0;

void fragment() {
	float since = fract(TIME * 0.8 - UV.x / (count + 1.0));
	ALBEDO = style_light.rgb;
	EMISSION = style_light.rgb * energy * style_glow * (0.22 + 0.9 * exp(-since * 5.0));
	ROUGHNESS = 0.4;
}
