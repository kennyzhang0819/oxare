shader_type spatial;

// A bean's wrap, measured on the bean itself so any length wears the same pattern: trim caps, a stripe of the danger
// light either side of a body one at each end of the straight part, and the panel between them dotted in staggered rows.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

uniform float radius = 0.5;
uniform float span = 2.0;

const float COLUMNS = 10.0;
const float ROW = 0.22;
const float DOT = 0.055;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// In from the nearer tip, along the axis.
	float t = span * 0.5 - abs(local.y);
	float w = fwidth(local.y);
	float stripe = band(t, radius - 0.05, radius, w) + band(t, radius + 0.12, radius + 0.17, w);
	vec3 col = style_trim.rgb * band(t, -1.0, radius - 0.05, w) + style_danger.rgb * stripe
		+ style_body.rgb * band(t, radius, radius + 0.12, w) + style_panel.rgb * band(t, radius + 0.17, 1e3, w);
	float rows = max(1.0, floor((span - 2.0 * (radius + 0.17) - 2.0 * DOT) / ROW));
	float row = clamp(round(local.y / ROW + (rows - 1.0) * 0.5), 0.0, rows - 1.0);
	float turn = atan(local.z, local.x) / TAU * COLUMNS + mod(row, 2.0) * 0.5;
	vec2 off = vec2((fract(turn) - 0.5) * TAU * radius / COLUMNS, local.y - (row - (rows - 1.0) * 0.5) * ROW);
	float dotted = 1.0 - smoothstep(DOT - w * 0.7, DOT + w * 0.7, length(off));
	ALBEDO = mix(col, style_body.rgb, dotted);
	EMISSION = style_danger.rgb * stripe * 0.6 * style_glow;
	ROUGHNESS = wet(0.45);
	METALLIC = 0.05;
}
