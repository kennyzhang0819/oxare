// The palette of the style a level wears (styles/*.tres), set for every shader at once. Its colours are linear already:
// Godot does not convert a global one, whatever it is hinted.
global uniform vec4 style_deck;
global uniform vec4 style_rim;
global uniform vec4 style_recess;
global uniform vec4 style_body;
global uniform vec4 style_trim;
global uniform vec4 style_panel;
global uniform vec4 style_dark;
global uniform vec4 style_light;
global uniform vec4 style_loose;
global uniform vec4 style_launch;
global uniform vec4 style_danger;
global uniform vec4 style_glass;
// Tile size, share of double tiles, how much their shades differ, how strongly their edges catch the light.
global uniform vec4 style_tile;
// Seam width, how dark it is, how much it glows, how rough the deck is.
global uniform vec4 style_seam;
// A wall's bands, up from its middle: where the dark ends, where the light ends, where the line ends, how much the dark glows.
global uniform vec4 style_edge;
global uniform float style_glow;
global uniform float style_wet;

// A piece's four neutrals from dark to light: 0 dark, 1 panel, 2 trim, 3 body.
vec3 neutral(float tone) {
	vec3 c = mix(style_dark.rgb, style_panel.rgb, clamp(tone, 0.0, 1.0));
	c = mix(c, style_trim.rgb, clamp(tone - 1.0, 0.0, 1.0));
	return mix(c, style_body.rgb, clamp(tone - 2.0, 0.0, 1.0));
}

// Pictures are drawn in four greys, one for each neutral; this is which of them a grey is.
float tone_of(float grey) {
	return grey < 0.412 ? (grey - 0.231) / 0.181 : grey < 0.741 ? 1.0 + (grey - 0.412) / 0.329 : 2.0 + (grey - 0.741) / 0.192;
}

// 0 what stays put, 1 what moves, 2 what launches, 3 what throws or pulls.
vec3 light_of(int which) {
	return which == 0 ? style_light.rgb : which == 1 ? style_loose.rgb : which == 2 ? style_launch.rgb : style_danger.rgb;
}

float wet(float roughness) {
	return mix(roughness, roughness * 0.35, style_wet);
}
