shader_type canvas_item;

// Frosted glass for anything drawn in translucent white: what is behind it blurred, then its own white over that. Dark
// parts (shadows, text) are left as they are drawn.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// Screen pixels to a UI pixel.
uniform float px = 1.0;

const float BLUR = 14.0;
const int TAPS = 16;

void fragment() {
	if (COLOR.r > 0.5) {
		vec3 behind = vec3(0.0);
		float all = 0.0;
		for (int i = 0; i < TAPS; i++) {
			// A golden-angle spiral, weighted like a gaussian.
			float r = sqrt((float(i) + 0.5) / float(TAPS));
			vec2 at = vec2(cos(float(i) * 2.399963), sin(float(i) * 2.399963)) * r * BLUR * px;
			float w = exp(-2.0 * r * r);
			behind += w * textureLod(screen, SCREEN_UV + at * SCREEN_PIXEL_SIZE, 2.0 + log2(px)).rgb;
			all += w;
		}
		COLOR = vec4(mix(behind / all, COLOR.rgb, COLOR.a), min(COLOR.a * 4.0, 1.0));
	}
}
