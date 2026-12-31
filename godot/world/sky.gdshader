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
// Clouds standing along the horizon, how many of them.
uniform float banks : hint_range(0.0, 1.0) = 0.0;
uniform int steps : hint_range(8, 64) = 32;

// The sky without its clouds: the horizon takes the sun's colour on the sun's side.
vec3 gradient(vec3 d, vec3 sun) {
	float side = dot(normalize(d.xz + 1e-4), normalize(sun.xz + 1e-4)) * 0.5 + 0.5;
	vec3 low = mix(horizon, sunward, pow(side, 3.0) * (1.0 - smoothstep(0.0, 0.5, d.y)));
	// It starts from the haze the sea fades into, so there is no line where they meet.
	low = mix(haze, low, smoothstep(0.0, 0.11, d.y));
	return mix(low, zenith, smoothstep(0.0, 0.62, d.y));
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

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// One row of clouds along the horizon, heaped up of round puffs, big ones low and small ones on top. `a` is how far round
// the compass, in turns, `y` how far up, both as the eye sees them. Gives how squarely the light falls, and in `y` how solid.
vec2 heaps(float a, float y, float row, float tall, vec3 to_light) {
	vec2 found = vec2(0.0);
	float nearest = -1.0;
	for (int size = 0; size < 3; size++) {
		float around = float(int[3](34, 67, 131)[size]);
		float cell = TAU / around;
		float x = a * around;
		for (int k = -1; k <= 1; k++) {
			float id = floor(x) + float(k);
			float own = mod(id, around);
			vec2 key = vec2(own + float(size) * 200.0, row * 91.0);
			float r = cell * mix(0.55, 0.95, chance(key));
			float mid = id + 0.5 + 0.5 * (chance(key + 7.3) - 0.5);
			// Whole stretches have none.
			float mass = smoothstep(0.66 - 0.3 * banks, 0.86 - 0.2 * banks, textureLod(cover, vec2(own / around * 2.0, row), 0.0).r);
			float foot = mass * tall * mix(0.35, 1.0, chance(key + 3.1)) - r * 0.75;
			vec2 off = vec2((x - mid) * cell, y - foot);
			float out_by = length(off) / r;
			if (out_by >= 1.0 || mass <= 0.0) {
				continue;
			}
			float stands = sqrt(1.0 - out_by * out_by);
			float solid = smoothstep(1.0, 0.82, out_by) * smoothstep(0.0, 0.15, mass);
			float light = 0.5 + 0.5 * dot(vec3(off / r, stands), to_light);
			// Puffs run into each other, so no one of them is outlined.
			float front = smoothstep(-0.02, 0.03, stands * r - nearest);
			found.x = found.y == 0.0 ? light : mix(found.x, light, front * solid);
			found.y = max(found.y, solid);
			nearest = max(nearest, stands * r);
		}
	}
	return found;
}

// Two rows of them, the further one paler, each melting into the haze at its foot.
vec3 far_clouds(vec3 back, vec3 d, float time, vec3 sun) {
	float a = atan(d.x, -d.z) / TAU;
	float from_sun = atan(d.x, -d.z) - atan(sun.x, -sun.z);
	vec3 to_light = normalize(vec3(-sin(from_sun), 0.7, -0.35 * cos(from_sun)));
	float side = 0.5 + 0.5 * cos(from_sun);
	for (int k = 0; k < 2; k++) {
		float near = float(k);
		float at = a + time * (0.00006 + 0.00006 * near) + 0.37 * near;
		vec2 frayed = vec2(textureLod(cover, vec2(at * 16.0, d.y * 2.5), 0.0).r, textureLod(cover, vec2(at * 16.0 + 0.4, d.y * 2.5), 0.0).r) - 0.5;
		vec2 seen = heaps(at + frayed.x * 0.008, d.y + frayed.y * 0.045, 0.13 + 0.41 * near, mix(0.15, 0.085, near), to_light);
		float light = clamp(seen.x + frayed.x * 0.5, 0.0, 1.0);
		vec3 c = mix(cloud_shade, mix(cloud_lit, sunward, 0.4 * side), smoothstep(0.2, 0.85, light));
		c = mix(haze, c, smoothstep(-0.01, 0.1, d.y) * mix(0.55, 0.8, near));
		back = mix(back, c, seen.y * smoothstep(0.0, 0.04, d.y));
	}
	return back;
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
		if (banks > 0.0 && EYEDIR.y > 0.0 && EYEDIR.y < 0.32) {
			back = far_clouds(back, EYEDIR, TIME, LIGHT0_DIRECTION);
		}
		back += LIGHT0_COLOR * (halo(near_sun) + sun_disc * smoothstep(0.9990, 0.9995, near_sun));
		COLOR = back * HALF_RES_COLOR.a + HALF_RES_COLOR.rgb;
	}
}
