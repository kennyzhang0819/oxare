shader_type spatial;

// A treadmill's rods, all of them one mesh: each is turned about its own axis for the belt having run `travel` along.
// UV2 holds how far along the belt a rod lies, and its radius. Turned back by where it lies, the marks on the rods' tops
// line up into one pattern: flutes cut along each, and rows of light running the way the belt does.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

instance uniform float travel = 0.0;

varying flat float r;

void vertex() {
	r = UV2.y;
	float a = -(UV2.x + travel) / UV2.y;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 axis = vec2(-UV2.y - 0.045, UV2.x);
	VERTEX.yz = axis + turn * (VERTEX.yz - axis);
	NORMAL.yz = turn * NORMAL.yz;
}

void fragment() {
	float across = abs(fract(UV.y) - 0.5);
	float line = band(across, -1.0, 0.014, length(vec2(dFdx(UV.y), dFdy(UV.y))));
	float flutes = UV.x * 12.0;
	float flute = band(abs(fract(flutes) - 0.5), -1.0, 0.08, length(vec2(dFdx(flutes), dFdy(flutes))));
	// Two pulses to a turn, so they meet themselves behind it.
	float since = fract(UV.x * 2.0);
	ALBEDO = mix(metal(mix(2.5, 0.2, flute)) * mix(1.0, 0.8, style_wet), style_light.rgb, line);
	EMISSION = style_light.rgb * line * style_glow * (0.16 + exp(-since * 4.0));
	ROUGHNESS = wet(0.45);
	METALLIC = 0.4 * (1.0 - line);
}
