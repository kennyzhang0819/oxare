shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// The glare of something bright, always facing the eye: a soft round of light and long fine rays, twinkling. Mixed in
// rather than added, or it would be lost against a pale sky.
#include "style.gdshaderinc"

instance uniform int hue = 0;

// Half its size across, in the mesh's own units.
uniform float reach = 0.95;
uniform float round_glow : hint_range(0.0, 1.0) = 0.5;
uniform float fineness = 42.0;

varying vec2 at;
varying float twinkle;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	mat4 face = mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
	at = (UV - 0.5) * 2.0;
	// Two beside each other never flash together.
	float own = dot(MODEL_MATRIX[3].xz, vec2(1.7, 2.3));
	twinkle = 0.72 + 0.12 * sin(TIME * 2.3 + own) + 0.55 * pow(max(sin(TIME * 1.1 + own), 0.0), 18.0);
	// Laid flat or upright, its corners are where its picture says.
	VERTEX = vec3(at.x, -at.y, 0.0) * reach;
}

float ray(vec2 p, float far) {
	return exp(-abs(p.x) * fineness) * pow(max(1.0 - abs(p.y) / far, 0.0), 2.5);
}

void fragment() {
	float r = length(at);
	float rays = ray(at, 1.0) + ray(at.yx, 0.85);
	vec2 slant = vec2(at.x + at.y, at.x - at.y) * 0.7071;
	rays += 0.6 * (ray(slant, 0.42) + ray(slant.yx, 0.42));
	float soft = pow(max(1.0 - r, 0.0), 2.5) * round_glow;
	float a = clamp((rays + soft) * twinkle, 0.0, 1.0);
	ALBEDO = mix(light_of(hue), vec3(1.0), clamp(rays * 1.2, 0.15, 0.9)) * 1.5;
	ALPHA = a * COLOR.a;
}
