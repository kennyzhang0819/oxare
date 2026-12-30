shader_type spatial;

// A platform's rounded lip.
#include "style.gdshaderinc"

void fragment() {
	ALBEDO = style_rim.rgb * mix(1.0, 0.75, style_wet);
	ROUGHNESS = wet(0.35);
	METALLIC = 0.05;
}
