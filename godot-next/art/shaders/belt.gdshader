shader_type spatial;

// A treadmill's rods, all of them one mesh: each is turned about its own axis for the belt having run `travel` along.
// UV2 holds how far along the belt a rod lies, and its radius. Turned back by where it lies, the chevrons on the rods'
// tops line up into one pattern.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float energy = 0.6;
instance uniform float travel = 0.0;

void vertex() {
	float a = -(UV2.x + travel) / UV2.y;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 axis = vec2(-0.5, UV2.x);
	VERTEX.yz = axis + turn * (VERTEX.yz - axis);
	NORMAL.yz = turn * NORMAL.yz;
}

void fragment() {
	ALBEDO = texture(paint, UV).rgb;
	EMISSION = texture(glow, UV).rgb * energy;
	ROUGHNESS = 0.5;
}
