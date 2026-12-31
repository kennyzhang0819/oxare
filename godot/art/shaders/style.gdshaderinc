// The palette everything is painted from (styles/rain.tres), set for every shader at once. Its colours are linear already:
// Godot does not convert a global one, whatever it is hinted.
global uniform vec4 style_deck;
global uniform vec4 style_rim;
global uniform vec4 style_recess;
global uniform vec4 style_black;
global uniform vec4 style_iron;
global uniform vec4 style_grey;
global uniform vec4 style_white;
global uniform vec4 style_glass;
global uniform vec4 style_light;
// Tile size, share of double tiles, how much their shades differ, how strongly their edges catch the light.
global uniform vec4 style_tile;
// Seam width, how dark it is, how much it glows, how rough the deck is.
global uniform vec4 style_seam;
// Half the height of the line of light in a platform's edge, and how far it spills.
global uniform vec2 style_edge;
global uniform float style_glow;
// How far a level is lit: its platforms' edges glow with it.
global uniform float style_awake;
global uniform float style_wet;

// The metals from dark to light: 0 black, 1 iron, 2 grey, 3 white.
vec3 metal(float tone) {
	vec3 c = mix(style_black.rgb, style_iron.rgb, clamp(tone, 0.0, 1.0));
	c = mix(c, style_grey.rgb, clamp(tone - 1.0, 0.0, 1.0));
	return mix(c, style_white.rgb, clamp(tone - 2.0, 0.0, 1.0));
}

float wet(float roughness) {
	return mix(roughness, roughness * 0.35, style_wet);
}

// What metal mirrors besides what is round it, along a ray in the world: a light sky overhead and a bright skyline. Under
// an even sky it would have nothing to mirror, and look like glass or paint.
float studio(vec3 ray) {
	float over = (ray.y - 0.03) / 0.16;
	return 0.42 * smoothstep(0.35, 0.95, ray.y) + 0.2 * exp(-over * over);
}
