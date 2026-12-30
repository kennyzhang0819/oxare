shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// An endless sea riding along with the camera: slow ripples, the sky mirrored at a glance, a soft sun glint, and the
// shadows of the cloud deck drifting over it.
#include "noise.gdshaderinc"
#include "srgb.gdshaderinc"

uniform vec3 deep : source_color;
uniform vec3 shallow : source_color;
uniform vec3 sky : source_color;
uniform vec3 haze : source_color;
uniform float fog;
uniform vec3 sun;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec2 rp = p * 0.35 + vec2(TIME * 0.012, -TIME * 0.008);
	const float e = 0.05;
	vec2 g = vec2(fbm(rp + vec2(e, 0.0), 5) - fbm(rp - vec2(e, 0.0), 5), fbm(rp + vec2(0.0, e), 5) - fbm(rp - vec2(0.0, e), 5)) * 0.25;
	float tone = fbm(p * 0.03 + vec2(TIME * 0.006, -TIME * 0.004), 3);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 v = normalize(CAMERA_POSITION_WORLD - world);
	float fres = 0.04 + 0.96 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
	vec3 col = mix(mix(deep, shallow, smoothstep(0.3, 0.7, tone)), sky, fres);
	col += vec3(1.0, 0.99, 0.95) * pow(max(dot(n, normalize(sun + v)), 0.0), 140.0) * 0.12;
	col *= 1.0 - 0.16 * cloud_cover(p, TIME, 5);
	// The haze is mixed as the eye sees it, not as light adds up, which keeps the far sea blue.
	float far = fog * VERTEX.z;
	ALBEDO = to_linear(mix(to_srgb(col), to_srgb(haze), 1.0 - exp(-far * far)));
}
