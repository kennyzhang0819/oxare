shader_type canvas_item;

// Smoked glass: what is behind a panel, blurred, under the panel's own colour.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// In UI pixels.
uniform float blur = 16.0;
// The panel's own alpha at its middle, less than which is its rounded edge.
uniform float solid : hint_range(0.05, 1.0) = 0.5;

const int TAPS = 16;

varying flat float scale;

void vertex() {
	scale = length((SCREEN_MATRIX * CANVAS_MATRIX * MODEL_MATRIX)[0].xy) * 0.5;
}

void fragment() {
	float px = scale / SCREEN_PIXEL_SIZE.x;
	vec3 behind = vec3(0.0);
	float all = 0.0;
	for (int i = 0; i < TAPS; i++) {
		// A golden-angle spiral, weighted like a gaussian.
		float r = sqrt((float(i) + 0.5) / float(TAPS));
		float a = float(i) * 2.399963;
		float w = exp(-2.0 * r * r);
		behind += w * textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * r * blur * px * SCREEN_PIXEL_SIZE, 2.0 + log2(px)).rgb;
		all += w;
	}
	COLOR = vec4(mix(behind / all, COLOR.rgb, COLOR.a), min(COLOR.a / solid, 1.0));
}
