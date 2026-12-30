shader_type spatial;

// The casing of what can be shoved about: a steel frame round an iron panel on every face, a black gap between them, and a
// white bracket at every corner. UV2 is the face's size in units, so the frame is as wide on any box.
#include "bands.gdshaderinc"
#include "style.gdshaderinc"

uniform float frame = 0.14;
uniform float gap = 0.018;
// How far a bracket reaches along each edge.
uniform float reach = 0.36;
uniform float shine : hint_range(0.0, 2.0) = 0.5;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float small = min(1.0, min(UV2.x, UV2.y) * 0.75);
	vec2 at = UV * UV2;
	vec2 deep = min(at, UV2 - at) / small;
	float edge = min(deep.x, deep.y);
	float w = length(fwidth(at)) * 0.7 / small;
	float panel = band(edge, frame, 1e3, w);
	float seam = band(edge, frame - gap, frame + gap, w);
	float mark = band(max(deep.x, deep.y), -1.0, reach, w) * (1.0 - panel);
	vec2 grain_at = vec2(local.x + local.z, local.y) * vec2(1.4, 95.0);
	float grain = (noise(grain_at) - 0.5) * (1.0 - smoothstep(0.25, 0.8, fwidth(grain_at.y))) * (1.0 - mark);
	vec3 color = mix(metal(3.0), metal(1.0), panel);
	color = mix(mix(color, metal(4.0), mark), metal(0.0), seam);
	ALBEDO = color * (1.0 + 0.2 * grain) * mix(1.0, 0.8, style_wet);
	EMISSION = metal(4.0) * mark * (1.0 - seam) * shine;
	ROUGHNESS = clamp(wet(0.5) + 0.12 * grain, 0.05, 1.0);
	METALLIC = 0.35 * (1.0 - mark);
}
