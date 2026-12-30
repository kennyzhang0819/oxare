shader_type canvas_item;

// The title in the menu buttons' frosted fill and border, the border thicker along the top, over a soft shadow. The
// texture is the letters' fill, `ring` the letters with their border.
uniform sampler2D ring : filter_linear_mipmap;

void fragment() {
	float fill = texture(TEXTURE, UV).a;
	float edge = max(texture(ring, UV).a - fill, 0.0);
	float white = 0.32 * fill + 0.75 * edge;
	float shade = 0.12 * textureLod(ring, UV - vec2(0.0, 0.04), 5.0).a * (1.0 - fill) * (1.0 - edge);
	float a = white + shade;
	COLOR = vec4(mix(vec3(0.063, 0.137, 0.227), vec3(1.0), white / max(a, 1e-4)), a);
}
