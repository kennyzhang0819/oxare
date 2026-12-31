// The palette everything is painted from (styles/rain.tres), set for every shader at once. Its colours are linear already:
// Godot does not convert a global one, whatever it is hinted.
global uniform vec4 style_deck;
global uniform vec4 style_rim;
global uniform vec4 style_black;
global uniform vec4 style_iron;
global uniform vec4 style_grey;
global uniform vec4 style_white;
global uniform vec4 style_glass;
global uniform vec4 style_light;
// The colours a circuit can have besides that.
global uniform vec4 style_rose;
global uniform vec4 style_gold;
global uniform vec4 style_aqua;
global uniform vec4 style_violet;
// The plane a room stands on.
global uniform vec4 style_ground;
// Tile size, share of double tiles, how much their shades differ, how strongly their edges catch the light.
global uniform vec4 style_tile;
// Seam width, how dark it is, how much it glows, how rough the deck is.
global uniform vec4 style_seam;
global uniform float style_glow;
global uniform float style_wet;

// The metals from dark to light: 0 black, 1 iron, 2 grey, 3 white.
vec3 metal(float tone) {
	vec3 c = mix(style_black.rgb, style_iron.rgb, clamp(tone, 0.0, 1.0));
	c = mix(c, style_grey.rgb, clamp(tone - 1.0, 0.0, 1.0));
	return mix(c, style_white.rgb, clamp(tone - 2.0, 0.0, 1.0));
}

// The colour of a circuit, as Paint.Hue counts them.
vec3 light_of(int hue) {
	return (hue == 1 ? style_rose : hue == 2 ? style_gold : hue == 3 ? style_aqua : hue == 4 ? style_violet : style_light).rgb;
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
