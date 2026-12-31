shader_type spatial;

// Metal with light running along it, as far as `reach`, in units; UV.x says how far along it is. Past that it only breathes,
// so that it can be told from what never lights.
#include "style.gdshaderinc"

instance uniform float reach = 0.0;

// Without light: which metal it is, and how brightly it breathes.
uniform float tone : hint_range(0.0, 3.0) = 2.6;
uniform float waits : hint_range(0.0, 1.0) = 0.2;

void fragment() {
	float lit = smoothstep(0.0, 0.3, reach - UV.x);
	float waiting = waits * (1.0 + 0.35 * sin(TIME * 2.0));
	ALBEDO = mix(metal(tone), style_light.rgb, lit);
	EMISSION = style_light.rgb * style_glow * mix(waiting, 1.0, lit);
	ROUGHNESS = 0.4;
}
