shader_type sky;
render_mode use_half_res_pass;

// A gradient under a volumetric cloud deck. Each sky pixel marches its view ray through the deck: the cover map says where
// clouds stand and how tall they billow, 3D noise erodes them into puffs, and a step toward the sun shades their
// undersides. Marched at half resolution: clouds are soft. The light and reflections on the level come from the plain
// gradient, which costs nothing and never flickers.
#include "air.gdshaderinc"

uniform sampler3D puffs : filter_linear, repeat_enable;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sunward : source_color;
// What the sea below throws back up at the level.
uniform vec3 below : source_color;
uniform float tint : hint_range(0.0, 1.0) = 0.5;
uniform vec3 cloud_lit : source_color;
uniform vec3 cloud_shade : source_color;
uniform float cloud_y = 40.0;
uniform float cloud_deep = 38.0;
uniform float sun_disc = 6.0;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform int steps : hint_range(8, 64) = 32;

// The sky without its clouds: the horizon takes the sun's colour on the sun's side.
vec3 gradient(vec3 d, vec3 sun) {
	float side = dot(normalize(d.xz + 1e-4), normalize(sun.xz + 1e-4)) * 0.5 + 0.5;
	vec3 low = mix(horizon, sunward, pow(side, 3.0) * (1.0 - smoothstep(0.0, 0.5, d.y)));
	// It starts from the haze the sea fades into, so there is no line where they meet.
	low = mix(haze, low, smoothstep(0.0, 0.11, d.y));
	return mix(low, zenith, smoothstep(0.0, 0.62, d.y));
}

float scatter(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float star_light(vec3 d, float time) {
	vec3 p = d * 140.0;
	vec3 i = floor(p);
	float here = scatter(i);
	float size = smoothstep(0.988, 1.0, here);
	vec3 off = fract(p) - 0.3 - 0.4 * vec3(scatter(i + 1.0), scatter(i + 2.0), scatter(i + 3.0));
	return size * smoothstep(0.32, 0.0, length(off)) * (0.75 + 0.25 * sin(time * (1.0 + 3.0 * here) + here * 400.0)) * smoothstep(0.02, 0.3, d.y);
}

// Soft top and bottom so the march never crosses a hard edge, which would show as bands.
float shape(float c, float h) {
	float tall = 0.35 + 0.65 * c;
	return smoothstep(-0.05, 0.35, h) * (1.0 - smoothstep(tall * 0.4, tall, h));
}

float density(vec3 p, float time) {
	float c = cloud_cover(p.xz, time);
	if (c <= 0.0) {
		return 0.0;
	}
	vec3 q = p / 58.0 + vec3(time * 0.004, 0.0, time * 0.0016);
	float puff = textureLod(puffs, q, 0.0).r * 0.7 + textureLod(puffs, q * 2.7, 0.0).r * 0.3;
	float h = (p.y - cloud_y) / cloud_deep + (puff - 0.5) * 0.45;
	return clamp(c * shape(c, h) * 1.35 - (1.0 - puff) * 0.42, 0.0, 1.0);
}

// Light gathered along the ray, and in `a` how much of the sky still shows through.
vec4 march(vec3 d, vec3 eye, float time, float jitter, vec3 sun) {
	float t0 = max((cloud_y - eye.y) / d.y, 0.0);
	float t1 = (cloud_y + cloud_deep - eye.y) / d.y;
	float dt = min(t1 - t0, 170.0) / float(steps);
	float t = t0 + dt * jitter;
	vec4 seen = vec4(0.0, 0.0, 0.0, 1.0);
	for (int i = 0; i < steps; i++) {
		vec3 p = eye + d * t;
		float den = density(p, time);
		if (den > 0.001) {
			vec3 s = p + sun * 9.0;
			float c = cloud_cover(s.xz, time);
			float shade = exp(-c * shape(c, (s.y - cloud_y) / cloud_deep) * 2.6);
			float a = 1.0 - exp(-den * dt * 0.15);
			seen.rgb += seen.a * a * mix(cloud_shade, cloud_lit, shade);
			seen.a *= 1.0 - a;
			if (seen.a < 0.02) {
				break;
			}
		}
		t += dt;
	}
	// Distant clouds melt into the haze.
	float far = exp(-t0 * 0.0016);
	return vec4(seen.rgb * far, mix(1.0, seen.a, far));
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		// The clouds as an even wash: what the level is lit by never flickers, and a white deck is not tinted blue.
		vec3 up = mix(gradient(EYEDIR, LIGHT0_DIRECTION), mix(cloud_shade, cloud_lit, 0.55), cloud_amount * 0.75 * smoothstep(0.0, 0.5, EYEDIR.y));
		vec3 light = EYEDIR.y > 0.0 ? up : mix(haze, below, smoothstep(0.0, 0.35, -EYEDIR.y));
		COLOR = mix(vec3(dot(light, vec3(0.2126, 0.7152, 0.0722))), light, tint);
	} else if (AT_HALF_RES_PASS) {
		vec4 seen = vec4(0.0, 0.0, 0.0, 1.0);
		if (EYEDIR.y > 0.012) {
			// A jitter of part of a step breaks up any slices without reading as grain.
			float jitter = 0.1 + 0.8 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			seen = march(EYEDIR, POSITION, TIME, jitter, LIGHT0_DIRECTION);
		}
		COLOR = seen.rgb;
		ALPHA = seen.a;
	} else {
		vec3 back = gradient(EYEDIR, LIGHT0_DIRECTION);
		float near_sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		back += LIGHT0_COLOR * (halo(near_sun) + sun_disc * smoothstep(0.9990, 0.9995, near_sun));
		if (stars > 0.0) {
			back += vec3(0.9, 0.95, 1.0) * star_light(EYEDIR, TIME) * stars * 1.6;
		}
		COLOR = back * HALF_RES_COLOR.a + HALF_RES_COLOR.rgb;
	}
}
