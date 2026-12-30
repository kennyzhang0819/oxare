shader_type sky;
render_mode use_half_res_pass;

// A gradient under a volumetric cloud deck. Each sky pixel marches its view ray through the deck: coverage decides
// where clouds stand and how tall they billow, 3D noise erodes the edges into puffs, and one step toward the sun shades
// their undersides. Distant clouds melt into the horizon haze. Marched at half resolution: clouds are soft.
#include "noise.gdshaderinc"

uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
// The hemisphere light on everything, read from the sky's light map: what faces up gets `above`, what faces down `below`.
uniform vec3 above : source_color;
uniform vec3 below : source_color;
uniform float fill;
uniform vec3 sun;
uniform float cloud_y = 40.0;
uniform float cloud_top = 75.0;

const int STEPS = 36;

// Soft top and bottom so the march never crosses a hard edge, which would show as bands.
float shape(float cover, float h) {
	float tall = 0.35 + 0.65 * cover;
	return smoothstep(-0.05, 0.4, h) * (1.0 - smoothstep(tall * 0.4, tall, h));
}

float density(vec3 p, float time) {
	float cover = cloud_cover(p.xz, time, 3);
	if (cover <= 0.0) {
		return 0.0;
	}
	float det = noise3(p * 0.07 + vec3(time * 0.25, 0.0, time * 0.1));
	float h = (p.y - cloud_y) / (cloud_top - cloud_y) + (det - 0.5) * 0.35;
	return clamp(cover * shape(cover, h) * 1.3 - (1.0 - det) * 0.35, 0.0, 1.0);
}

vec3 clouds(vec3 d, vec3 eye, vec3 back, float time, vec2 pixel) {
	float t0 = max((cloud_y - eye.y) / d.y, 0.0);
	float t1 = (cloud_top - eye.y) / d.y;
	if (d.y <= 0.01 || t1 <= 0.0 || t0 >= 2000.0) {
		return back;
	}
	float dt = min(t1 - t0, 160.0) / float(STEPS);
	// A quarter-step jitter breaks up any residual slices without reading as grain.
	float t = t0 + dt * (0.35 + 0.3 * fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715)))));
	vec3 acc = vec3(0.0);
	float trans = 1.0;
	for (int i = 0; i < STEPS; i++) {
		vec3 p = eye + d * t;
		float den = density(p, time);
		if (den > 0.0) {
			vec3 ps = p + sun * 8.0;
			float cs = cloud_cover(ps.xz, time, 3);
			float shade = exp(-cs * shape(cs, (ps.y - cloud_y) / (cloud_top - cloud_y)) * 2.4);
			float h = (p.y - cloud_y) / (cloud_top - cloud_y);
			vec3 light = mix(vec3(0.58, 0.65, 0.78), vec3(1.0, 0.99, 0.97), shade) * (0.86 + 0.14 * h);
			float a = 1.0 - exp(-den * dt * 0.14);
			acc += trans * a * light;
			trans *= 1.0 - a;
			if (trans < 0.03) {
				break;
			}
		}
		t += dt;
	}
	return mix(back, back * trans + acc, exp(-t0 * 0.0016));
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		// Blurred over a hemisphere this comes out as an even ramp from `below` to `above`.
		COLOR = mix(below, above, 0.5 + 0.75 * EYEDIR.y) * fill;
	} else if (AT_HALF_RES_PASS) {
		vec3 back = mix(horizon, top, smoothstep(0.04, 0.7, EYEDIR.y));
		COLOR = clouds(EYEDIR, POSITION, back, TIME, FRAGCOORD.xy);
	} else {
		COLOR = HALF_RES_COLOR.rgb;
	}
}
