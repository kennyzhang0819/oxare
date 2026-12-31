shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// What hangs in the way out: light the colours of the dusk, drifting in rings toward its middle.
#include "style.gdshaderinc"

instance uniform float strength = 1.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float r = length(at) / 1.3;
	float a = atan(at.y, at.x);
	float drift = sin(r * 13.0 + TIME * 1.6 + 0.7 * sin(a * 3.0 + TIME * 0.5)) * 0.5 + 0.5;
	vec3 c = mix(style_rose.rgb, style_gold.rgb, smoothstep(0.2, 1.0, r + 0.15 * sin(a * 2.0 - TIME * 0.4)));
	c = mix(c, vec3(1.0), 0.55 - 0.35 * r + 0.25 * drift);
	ALBEDO = c * 1.25;
	ALPHA = strength * mix(0.92, 0.5, r) * smoothstep(1.02, 0.96, r);
}
