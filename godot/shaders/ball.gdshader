shader_type spatial;
render_mode diffuse_lambert;

// Lacquered blue metal with lit seams. Its probe sees no shadows, so what it mirrors from under itself is dimmed here,
// as if in the ball's own shade.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D glow : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rough : filter_linear_mipmap_anisotropic;

const float SHADE = 0.55;

void fragment() {
	vec3 mirrored = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float lit = 1.0 - SHADE * smoothstep(0.0, 0.6, -mirrored.y);
	ALBEDO = texture(paint, UV).rgb * lit;
	METALLIC = 1.0;
	ROUGHNESS = texture(rough, UV).g * 0.6;
	EMISSION = texture(glow, UV).rgb * 1.1;
	CLEARCOAT = 0.6 * lit;
	CLEARCOAT_ROUGHNESS = 0.15;
}
