shader_type spatial;
render_mode shadows_disabled;

// An endless sea riding along with the camera, its waves fixed in the world: two sheets of ripples sliding over each
// other, lit and mirroring the sky like anything else, darker where the clouds stand over it. Molten, it is a dark crust
// drifting apart over what glows under it.
#include "air.gdshaderinc"

uniform sampler2D waves : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color;
uniform vec3 shallow : source_color;
uniform float roughness : hint_range(0.0, 1.0) = 0.16;
uniform float molten = 0.0;
uniform vec3 heat : source_color = vec3(1.0, 0.35, 0.08);
uniform float haze_density = 0.003;
uniform vec3 sun_color : source_color;
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 a = texture(waves, world / 46.0 + TIME * vec2(0.006, -0.004)).xy;
	vec2 b = texture(waves, world.yx / 17.0 + TIME * vec2(-0.008, 0.007)).xy;
	float far = clamp(-VERTEX.z / 500.0, 0.0, 1.0);
	NORMAL_MAP = vec3((a + b) * 0.5, 1.0);
	NORMAL_MAP_DEPTH = mix(0.85, 0.12, sqrt(far));
	float under = cloud_cover(world, TIME);
	ALBEDO = mix(shallow, deep, smoothstep(0.35, 0.65, texture(cover, world / 420.0).r)) * (1.0 - 0.28 * under);
	SPECULAR = 0.35;
	ROUGHNESS = mix(roughness, max(roughness, 0.42), far);
	if (molten > 0.0) {
		float crust = texture(cover, world / 190.0 + TIME * 0.0007).r * 0.65 + texture(cover, world.yx / 61.0 - TIME * 0.0011).r * 0.35;
		float crack = 1.0 - smoothstep(0.0, 0.045, abs(crust - 0.5));
		float pool = smoothstep(0.60, 0.72, crust);
		EMISSION = heat * (crack * crack + pool * 0.8) * molten * exp(-far * 1.5);
		ROUGHNESS = 0.85;
	}
	// The scene's own fog never quite covers it, which would leave a line along the horizon.
	float away = length(VERTEX);
	vec3 ray = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	FOG = vec4(haze + sun_color * halo(dot(ray, to_sun)), max(1.0 - exp(-away * haze_density), smoothstep(200.0, 800.0, away)));
}
