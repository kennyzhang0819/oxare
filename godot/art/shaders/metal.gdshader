shader_type spatial;

// One of the four metals, brushed along the level.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

uniform float tone : hint_range(0.0, 3.0) = 3.0;
uniform float brushed : hint_range(0.0, 1.0) = 0.6;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float metallic : hint_range(0.0, 1.0) = 0.35;
uniform float sheen : hint_range(0.0, 3.0) = 0.0;

varying vec3 local;
varying float top;

void vertex() {
	local = VERTEX;
	top = abs(NORMAL.y);
}

void fragment() {
	// Up a wall is across the grain, and along z on top.
	vec2 at = top > 0.7 ? local.xz : vec2(local.x + local.z, local.y);
	at *= vec2(1.4, 95.0);
	float seen = 1.0 - smoothstep(0.25, 0.8, fwidth(at.y));
	float grain = (noise(at) * 0.6 + noise(at * vec2(2.3, 2.7)) * 0.4 - 0.5) * brushed * seen;
	vec3 color = metal(tone);
	ALBEDO = color * (1.0 + 0.28 * grain) * mix(1.0, 0.8, style_wet);
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	EMISSION = color * style_light.rgb * studio(ray) * sheen;
	ROUGHNESS = clamp(wet(roughness) + 0.22 * grain, 0.05, 1.0);
	METALLIC = metallic;
}
