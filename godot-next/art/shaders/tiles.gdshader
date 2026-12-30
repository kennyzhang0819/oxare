shader_type spatial;

// The floor's small tiles, some of them double width, each in one of a few close shades with a lit edge and a shaded
// one. Worked out per pixel, so they are sharp under the ball and settle into one even shade far off. UV is in units.
#include "bands.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.7;
uniform float tile = 0.25;
uniform float shades = 5.0;
uniform float shade_step = 0.022;
uniform float bevel = 0.045;
uniform float bevel_strength = 0.055;

void fragment() {
	vec2 p = UV / tile;
	vec2 w = fwidth(p);
	float row = floor(p.y);
	// Cells pair up, the pairs shifted along in some rows; about a third of the pairs are one wide tile.
	float shift = step(0.5, hash(vec2(row, 7.0)));
	float pair = floor((p.x + shift) * 0.5);
	bool wide = hash(vec2(pair, row)) < 0.35;
	float col = wide ? pair * 2.0 - shift : floor(p.x);
	vec2 size = vec2(wide ? 2.0 : 1.0, 1.0);
	vec2 at = p - vec2(col, row);

	float shade = floor(hash(vec2(col, row) + 19.0) * shades) - (shades - 1.0) * 0.5;
	float lit = max(band(at.x, 0.0, bevel, w.x), band(at.y, 0.0, bevel, w.y));
	float dark = max(band(at.x, size.x - bevel, size.x, w.x), band(at.y, size.y - bevel, size.y, w.y));
	float near = 1.0 - smoothstep(0.35, 1.1, max(w.x, w.y));
	ALBEDO = color * (1.0 - near * (shade * shade_step - (lit - dark) * bevel_strength));
	ROUGHNESS = roughness;
}
