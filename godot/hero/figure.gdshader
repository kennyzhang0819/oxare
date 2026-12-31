shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// Cloth, hair and skin in soft shade with a bright rim against the sky. What hangs, by its UV.y from 0 where it is sewn on
// to 1 at its hem, sways: `sway` is how far its hem trails, in the figure's own space.
#include "res://art/shaders/style.gdshaderinc"

uniform vec3 color : source_color;
uniform float rim : hint_range(0.0, 2.0) = 0.55;
uniform float hangs : hint_range(0.0, 1.0) = 0.0;
instance uniform vec3 sway = vec3(0.0);
// Of an echo: how much of it is left as light.
instance uniform float ghost : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float w = UV.y * UV.y * hangs;
	VERTEX += sway * w;
	VERTEX.x += 0.018 * w * sin(TIME * 7.0 + VERTEX.z * 9.0) * (0.3 + length(sway) * 4.0);
	VERTEX.z += 0.018 * w * cos(TIME * 6.0 + VERTEX.x * 11.0) * (0.3 + length(sway) * 4.0);
}

void fragment() {
	float edge = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	ALBEDO = color;
	EMISSION = mix(style_white.rgb, style_light.rgb, 0.3) * pow(edge, 3.0) * rim * 0.45;
	ROUGHNESS = 0.6;
}
