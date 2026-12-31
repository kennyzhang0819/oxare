shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

// Low cloud lying on the plane of a room: thin wisps round the feet, and further off banks that stand higher and close up,
// until they are lost in the haze. Drawn over the whole view, each pixel marching its ray through the layer as far as what
// is seen there.
#include "air.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 lit : source_color;
uniform vec3 shade : source_color;
uniform vec3 sun_color : source_color;
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform float haze_density = 0.003;
uniform float amount : hint_range(0.0, 1.0) = 0.5;
// How high it lies near by, in units, and how much more for each unit further off.
uniform float high = 0.6;
uniform float rise = 0.022;
uniform int steps : hint_range(4, 32) = 12;

// Where the banks begin to stand up, and as far as any is drawn.
const float NEAR = 14.0;
const float FAR = 330.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// The fine part goes with distance, where steps are too long to catch it.
float wisps(vec2 p, float away, float time) {
	float broad = textureLod(cover, p / 170.0 + time * vec2(0.0011, 0.0005), 0.0).r;
	float fine = textureLod(cover, p.yx / 47.0 + time * vec2(-0.0016, 0.0021), 0.0).r;
	return mix(broad, fine, 0.45 * exp(-away * 0.018));
}

float top_at(float away) {
	return high + rise * max(away - NEAR, 0.0);
}

float density(vec3 p, float away, float time) {
	float far = smoothstep(NEAR, 110.0, away);
	float n = wisps(p.xz, away, time);
	float full = smoothstep(mix(0.46, 0.34, far) - 0.12 * amount, mix(0.72, 0.62, far), n);
	// Billows: the fuller it is, the higher it stands.
	float h = p.y / (top_at(away) * (0.2 + 0.8 * smoothstep(0.3, 0.72, n)));
	return full * (1.0 - smoothstep(0.1, 1.0, h));
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(depth, 1e-6), 1.0);
	seen.xyz /= seen.w;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 ray = (INV_VIEW_MATRIX * vec4(normalize(seen.xyz), 0.0)).xyz;
	// The top of the layer is a cone round the eye, so where the ray meets it is a straight line's sum.
	float over = eye.y - (high - rise * NEAR);
	float flat_in = (high - eye.y) / min(ray.y, -1e-5);
	float from = eye.y <= high ? 0.0 : flat_in <= NEAR && ray.y < 0.0 ? flat_in : over / max(rise - ray.y, 1e-5);
	float to = min(length(seen.xyz), FAR);
	if (ray.y < 0.0) {
		to = min(to, -eye.y / ray.y);
	}
	if (from >= to) {
		discard;
	}
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec3 sum = vec3(0.0);
	float through = 1.0;
	float before = from;
	for (int i = 0; i < steps; i++) {
		// Steps lengthen with distance.
		float s = float(i + 1) / float(steps);
		float next = mix(from, to, s * s);
		// Shaken only near by: far off the steps are so long that it would show as grain.
		float t = mix(before, next, 0.5 + 0.3 * (jitter - 0.5) * exp(-before * 0.03));
		float dt = next - before;
		before = next;
		vec3 p = eye + ray * t;
		float d = density(p, t, TIME);
		if (d < 0.002) {
			continue;
		}
		// Gone right before the eye. It is so low near by that what lies on the floor still shows through.
		float thick = mix(0.95, 0.3, smoothstep(6.0, 60.0, t)) * amount * smoothstep(1.0, 4.5, t);
		float a = (1.0 - exp(-d * dt * thick)) * (1.0 - smoothstep(FAR * 0.6, FAR, t));
		float h = clamp(p.y / top_at(t), 0.0, 1.0);
		float open = clamp(0.5 + 2.5 * (wisps(p.xz, t, TIME) - wisps(p.xz + to_sun.xz * 5.0, t, TIME)), 0.0, 1.0);
		vec3 c = mix(shade, lit, clamp(0.35 + 0.4 * h + 0.45 * open, 0.0, 1.0));
		c = mix(c, haze, 1.0 - exp(-t * haze_density * 1.1));
		sum += through * a * c;
		through *= 1.0 - a;
		if (through < 0.03) {
			break;
		}
	}
	float a = 1.0 - through;
	if (a < 0.002) {
		discard;
	}
	ALBEDO = sum / a + sun_color * halo(dot(ray, to_sun)) * 0.6;
	ALPHA = a;
}
