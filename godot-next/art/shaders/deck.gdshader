shader_type spatial;

// What the ball rolls on: tiles of the style's size, some of them double, each in one of a few close shades with a lit
// edge and a shaded one. Worked out per pixel, so they are sharp under the ball and settle into one even shade far off.
// UV is in units. In the rain it darkens, puddles gather, and drops ring in them.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

// Whose deck it is: a platform's, or in a neutral a loose board's or a block's.
uniform float tone : hint_range(-1.0, 3.0) = -1.0;

const float SHADES = 5.0;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The lean of the water's surface where rings spread from drops, one to a cell at a time.
vec2 rings(vec2 p, float time) {
	vec2 lean = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (1.3 + 0.9 * float(k)) + 17.3 * float(k);
		vec2 cell = floor(q);
		float due = time * 1.1 + hash(cell + 5.0) * 7.0;
		float age = fract(due);
		vec2 at = cell + 0.3 + 0.4 * vec2(hash(cell + floor(due)), hash(cell.yx + floor(due) + 3.0));
		vec2 off = q - at;
		float r = length(off);
		float wave = sin((r - age * 0.42) * 48.0) * exp(-abs(r - age * 0.42) * 22.0) * (1.0 - age);
		lean += off / max(r, 1e-3) * wave;
	}
	return lean;
}

void fragment() {
	vec2 p = UV / style_tile.x;
	vec2 w = fwidth(p);
	float row = floor(p.y);
	// Cells pair up, the pairs shifted along in some rows; a share of the pairs are one double tile.
	float shift = step(0.5, hash(vec2(row, 7.0)));
	float pair = floor((p.x + shift) * 0.5);
	bool wide = hash(vec2(pair, row)) < style_tile.y;
	float col = wide ? pair * 2.0 - shift : floor(p.x);
	vec2 size = vec2(wide ? 2.0 : 1.0, 1.0);
	vec2 at = p - vec2(col, row);

	float bevel = min(0.045, 0.012 / style_tile.x);
	float shade = (floor(hash(vec2(col, row) + 19.0) * SHADES) / (SHADES - 1.0) - 0.5) * style_tile.z;
	float lit = max(band(at.x, 0.0, bevel, w.x), band(at.y, 0.0, bevel, w.y));
	float dark = max(band(at.x, size.x - bevel, size.x, w.x), band(at.y, size.y - bevel, size.y, w.y));
	vec2 gap = min(at, size - at) * style_tile.x;
	vec2 gw = w * style_tile.x;
	float seam = style_seam.x > 0.0 ? max(band(gap.x, -1.0, style_seam.x * 0.5, gw.x), band(gap.y, -1.0, style_seam.x * 0.5, gw.y)) : 0.0;
	float near = 1.0 - smoothstep(0.35, 1.1, max(w.x, w.y));

	vec3 base = tone < 0.0 ? style_deck.rgb : neutral(tone);
	vec3 color = base * (1.0 + near * (shade + (lit - dark) * style_tile.w));
	color *= 1.0 - seam * style_seam.y;
	float rough = style_seam.w;
	if (style_wet > 0.0) {
		vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float level = smoothstep(0.85, 0.98, up.y) * style_wet;
		float pool = noise(world.xz * 0.33) * 0.65 + noise(world.xz * 1.1 + 9.0) * 0.35;
		float puddle = smoothstep(0.5, 0.62, pool + seam * 0.1) * level;
		color *= mix(mix(1.0, 0.72, style_wet), 0.5, puddle);
		rough = mix(rough * mix(1.0, 0.5, style_wet), 0.03, puddle);
		float close = 1.0 - smoothstep(10.0, 40.0, length(VERTEX));
		vec2 lean = rings(world.xz, TIME) * level * close * mix(0.05, 0.22, puddle);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up + vec3(lean.x, 0.0, lean.y)), 0.0)).xyz);
		SPECULAR = mix(0.5, 1.0, puddle);
		METALLIC = 0.35 * puddle;
	}
	ALBEDO = color;
	EMISSION = style_light.rgb * seam * style_seam.z * style_glow;
	ROUGHNESS = rough;
}
