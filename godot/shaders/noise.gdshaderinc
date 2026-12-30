// Smooth noise for the clouds and the sea, blended between random numbers in a texture (Scenery.grain): the clouds are
// marched, so it is read many times a pixel. The sky marches the cloud deck and the sea darkens under it, so both read
// the same cover from here.
uniform sampler2D grain : filter_linear, repeat_enable;

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain, (i + f + 0.5) / 256.0, 0.0).r;
}

float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 rg = textureLod(grain, (i.xy + vec2(37.0, 17.0) * i.z + f.xy + 0.5) / 256.0, 0.0).rg;
	return mix(rg.r, rg.g, f.z);
}

float fbm(vec2 p, int octaves) {
	float v = 0.0, a = 0.5;
	mat2 m = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6));
	for (int i = 0; i < octaves; i++) {
		v += a * noise(p);
		p = m * p;
		a *= 0.5;
	}
	// The octaves left out of five average to this.
	return v + (octaves < 5 ? 0.0625 : 0.0);
}

float cloud_cover(vec2 xz, float time, int octaves) {
	return smoothstep(0.42, 0.68, fbm(xz * 0.025 + vec2(time * 0.01, time * 0.004), octaves));
}
