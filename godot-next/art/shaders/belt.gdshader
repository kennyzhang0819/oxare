shader_type spatial;

// A treadmill's rods, all of them one mesh: each is turned about its own axis for the belt having run `travel` along.
// UV2 holds how far along the belt a rod lies, and its radius. Turned back by where it lies, the chevrons on the rods'
// tops line up into one pattern.
#include "style.gdshaderinc"

uniform sampler2D picture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float energy = 0.8;
instance uniform float travel = 0.0;

void vertex() {
	float a = -(UV2.x + travel) / UV2.y;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 axis = vec2(-0.5, UV2.x);
	VERTEX.yz = axis + turn * (VERTEX.yz - axis);
	NORMAL.yz = turn * NORMAL.yz;
}

void fragment() {
	vec3 lit = texture(glow, UV).rgb;
	float mask = max(lit.r, max(lit.g, lit.b));
	ALBEDO = mix(neutral(tone_of(texture(picture, UV).g)), style_launch.rgb, mask);
	EMISSION = style_launch.rgb * mask * energy * style_glow;
	ROUGHNESS = wet(0.5);
}
