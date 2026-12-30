shader_type spatial;

// Lacquered blue metal in eight panels, split by four great circles: a groove along each with a bright bevel either
// side, and cyan light dashes running in it.
#include "bands.gdshaderinc"

uniform vec3 top : source_color;
uniform vec3 middle : source_color;
uniform vec3 bottom : source_color;
uniform vec3 bevel : source_color;
uniform vec3 groove : source_color;
uniform vec3 light : source_color;
uniform float energy = 2.0;
uniform float dashes = 4.0;

// Three circles square to each other and one across their corner, turned so that last one is the ball's equator.
const vec3 AXES[4] = {vec3(0.0, 1.0, 0.0), vec3(0.816497, 0.577350, 0.0), vec3(-0.408248, 0.577350, 0.707107), vec3(-0.408248, 0.577350, -0.707107)};

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 p = normalize(local);
	float w = length(fwidth(p));
	float rim = 0.0;
	float cut = 0.0;
	float dash = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 axis = AXES[i];
		float d = abs(dot(p, axis));
		rim = max(rim, band(d, -1.0, 0.08, w));
		cut = max(cut, band(d, -1.0, 0.043, w));
		// How far round this circle, in dashes.
		vec3 u = normalize(cross(axis, i == 0 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)));
		float turn = (atan(dot(p, cross(axis, u)), dot(p, u)) / TAU + 0.5) * dashes + float(i) * 0.37;
		float along = abs(fract(turn) - 0.5) / dashes * TAU;
		dash = max(dash, band(d, -1.0, 0.019, w) * band(along, -1.0, 0.31 / dashes * TAU, w));
	}
	vec3 body = p.y > 0.0 ? mix(middle, top, p.y) : mix(middle, bottom, -p.y);
	ALBEDO = mix(mix(mix(body, bevel, rim), groove, cut), light, dash);
	METALLIC = 1.0;
	ROUGHNESS = mix(0.1, 0.4, cut);
	EMISSION = light * dash * energy;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.12;
}
