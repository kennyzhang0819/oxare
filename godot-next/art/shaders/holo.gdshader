shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;

// A jump pad's hovering squares, breathing in and out on x / z. Each is a little behind the one below (UV.x counts
// them), so they ripple upward.
#include "style.gdshaderinc"

uniform float alpha : hint_range(0.0, 1.0) = 0.6;

const float PERIOD = 1.6;
const float AMP = 0.12;
const float LAG = 0.55;
const float TAPER = 0.07;

void vertex() {
	VERTEX.xz *= 1.0 - TAPER * UV.x + AMP * sin(TAU * TIME / PERIOD - LAG * UV.x);
}

void fragment() {
	ALBEDO = style_launch.rgb * mix(1.0, style_glow, 0.35);
	ALPHA = alpha;
}
