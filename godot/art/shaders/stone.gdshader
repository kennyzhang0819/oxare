shader_type spatial;

// Smooth pale stone. Low down it takes the colour of the plane it stands on, and a face that looks up is a touch lighter.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

uniform float tone : hint_range(0.0, 3.0) = 3.0;
uniform float lift = 1.0;

varying vec3 world;
varying vec3 up;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 c = metal(tone) * lift;
	float grain = noise(world.xz * 3.0 + world.y * 5.0) * 0.6 + noise(world.xy * 11.0 + world.z * 7.0) * 0.4 - 0.5;
	c *= 1.0 + 0.035 * grain;
	c = mix(c, c * style_ground.rgb * 1.25, 0.45 * exp(-max(world.y, 0.0) * 1.6) * (1.0 - max(up.y, 0.0)));
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}
