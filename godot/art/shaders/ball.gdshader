shader_type spatial;

// Metal off the lathe, with a black band round its middle, a thin line of light in that, and a ring cut round each
// pole, so its roll can be read from any side.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

global uniform vec4 style_ball;
global uniform vec4 style_ball_groove;
global uniform vec4 style_ball_light;
global uniform float style_ball_outline;

uniform float metallic : hint_range(0.0, 1.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.25;
// Half widths of the band and the line in it, as shares of the radius.
uniform float belt = 0.11;
uniform float line = 0.026;
uniform float sheen : hint_range(0.0, 3.0) = 1.8;

// The band leans a little, or a ball at rest would only show a level stripe.
const vec3 AXIS = vec3(0.35, 0.89, 0.29);

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float d = abs(dot(normalize(local), normalize(AXIS)));
	float w = fwidth(d);
	float dark = max(band(d, -1.0, belt, w), band(d, 0.84, 0.862, w));
	float lit = band(d, -1.0, line, w);
	// Fine rings, as a lathe leaves them, gone before they would shimmer.
	float turned = (hash(vec2(floor(d * 90.0), 3.0)) - 0.5) * (1.0 - smoothstep(0.3, 1.0, w * 90.0));
	vec3 body = style_ball.rgb * (1.0 + 0.10 * turned);
	ALBEDO = mix(mix(body, style_ball_groove.rgb, dark), style_ball_light.rgb, lit);
	METALLIC = metallic * (1.0 - 0.8 * dark);
	ROUGHNESS = mix(roughness + 0.10 * turned, 0.42, dark);
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	ray.y += 0.05 * turned;
	vec3 mirrored = body * style_ball_light.rgb * studio(ray) * sheen;
	float edge = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	EMISSION = mirrored * (1.0 - dark) + style_ball_light.rgb * (lit + style_ball_outline * edge * edge * edge) * style_glow;
}
