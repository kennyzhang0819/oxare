shader_type spatial;

// Light to collect, polished: each facet goes from deep to bright as it turns, flashes white as it meets the light, and a
// gleam runs up the whole of it now and then.
#include "style.gdshaderinc"

instance uniform int hue = 0;

varying float up;

void vertex() {
	up = VERTEX.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float face = abs(dot(n, VIEW));
	vec3 mirrored = reflect(-VIEW, n);
	// Lights that are not there, over either shoulder of the eye.
	float flash = pow(max(dot(mirrored, normalize(vec3(0.5, 0.45, 0.75))), 0.0), 10.0) + 0.6 * pow(max(dot(mirrored, normalize(vec3(-0.7, 0.2, 0.6))), 0.0), 14.0);
	float gleam = (up * 1.0 + 0.6 - fract(TIME * 0.3) * 4.0) / 0.09;
	flash += 0.8 * exp(-gleam * gleam);
	vec3 light = light_of(hue);
	ALBEDO = light * 0.5;
	EMISSION = light * style_glow * mix(0.18, 0.85, face * face) + vec3(1.0, 0.97, 0.9) * flash * 1.6;
	ROUGHNESS = 0.15;
	METALLIC = 0.4;
}
