shader_type spatial;

// A line of light with a pulse running along it, the way a launcher sends the ball: up a strip's picture, or with `steps`
// from one ring to the next, which UV.x counts.
#include "style.gdshaderinc"

uniform float steps = 0.0;
uniform float pace = 0.8;
uniform float energy = 1.0;

void fragment() {
	float along = steps > 0.0 ? UV.x / steps : 1.0 - UV.y;
	float since = fract(TIME * pace - along);
	ALBEDO = style_light.rgb;
	EMISSION = style_light.rgb * energy * style_glow * (0.16 + exp(-since * 4.0));
	ROUGHNESS = 0.4;
}
