shader_type spatial;

// Black and white on a slant, for what hits back. They wind round the piece's y axis, or else cross its x.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

uniform bool winding = true;
// How many go round when they wind, and how many to a unit up it, or along it when they don't.
uniform float count = 12.0;
uniform float slant = 1.6;
uniform float shine : hint_range(0.0, 2.0) = 0.35;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float r = length(local.xz);
	float at = winding ? atan(local.x, local.z) / TAU * count + local.y * slant : (local.x + local.y + local.z) * slant;
	// Not of `at` itself, which jumps where a winding one closes.
	float w = length(fwidth(local)) * (winding ? count / (TAU * max(r, 0.05)) + slant : slant * 1.7);
	float white = clamp((abs(fract(at) - 0.5) - 0.25) / max(w, 1e-4) + 0.5, 0.0, 1.0);
	white = mix(white, 0.5, smoothstep(0.5, 1.2, w));
	ALBEDO = mix(metal(0.0), metal(4.0), white) * mix(1.0, 0.8, style_wet);
	EMISSION = metal(4.0) * white * shine;
	ROUGHNESS = wet(0.55);
	METALLIC = 0.1;
}
