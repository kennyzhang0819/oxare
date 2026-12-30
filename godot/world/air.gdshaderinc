// What the sky and the sea share: the haze where they meet, and the clouds, which the sky marches through and the sea lies
// in the shadow of.
uniform sampler2D cover : filter_linear, repeat_enable;
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.5;
uniform vec3 haze : source_color;
uniform float sun_halo = 0.18;

const float COVER_SPAN = 1100.0;

float cloud_cover(vec2 xz, float time) {
	float from = mix(0.86, 0.14, cloud_amount);
	return smoothstep(from, from + 0.24, textureLod(cover, xz / COVER_SPAN + vec2(time * 0.0004, time * 0.00016), 0.0).r);
}

// The bright air round the sun, `near` being how squarely it is looked at.
float halo(float near) {
	near = max(near, 0.0);
	return sun_halo * (pow(near, 24.0) + 0.4 * pow(near, 5.0));
}
