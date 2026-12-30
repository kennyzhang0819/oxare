shader_type spatial;

// A treadmill's rods, all of them one mesh: each is turned about its own axis for the belt having run `travel` along.
// UV2 holds how far along the belt a rod lies, and its radius. Turned back by where it lies, the arrows on the rods' tops
// line up into one pattern.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

instance uniform float travel = 0.0;

varying flat float r;

void vertex() {
	r = UV2.y;
	float a = -(UV2.x + travel) / UV2.y;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 axis = vec2(-0.5, UV2.x);
	VERTEX.yz = axis + turn * (VERTEX.yz - axis);
	NORMAL.yz = turn * NORMAL.yz;
}

void fragment() {
	// Two arrows to a turn, so they meet themselves behind it.
	float around = UV.x * 2.0;
	float across = abs(fract(UV.y) - 0.5);
	float at = fract(around - across * 0.9);
	float w = max(length(vec2(dFdx(UV.y), dFdy(UV.y))) * 0.9, 1e-4) + 0.012;
	float mark = smoothstep(0.0, w, at) * (1.0 - smoothstep(0.16, 0.16 + w, at)) * (1.0 - smoothstep(0.27, 0.27 + w, across));
	ALBEDO = mix(metal(0.6), metal(4.0), mark) * mix(1.0, 0.8, style_wet);
	EMISSION = metal(4.0) * mark * 0.45;
	ROUGHNESS = wet(0.45);
	METALLIC = 0.4 * (1.0 - mark);
}
