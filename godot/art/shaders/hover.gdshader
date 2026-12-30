shader_type spatial;

// Steel hoops hanging over the goal, each drifting up and down a little after the one below. UV.x counts them.
#include "style.gdshaderinc"

uniform float energy = 0.5;

void vertex() {
	VERTEX.y += 0.09 * sin(TIME * 1.3 - UV.x * 0.9);
}

void fragment() {
	ALBEDO = metal(3.0);
	EMISSION = style_light.rgb * energy * style_glow * max(0.0, -NORMAL.y + 0.4);
	ROUGHNESS = wet(0.35);
	METALLIC = 0.5;
}
