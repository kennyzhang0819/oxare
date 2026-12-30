shader_type spatial;

// A plain coat of one of the style's neutrals, or with `tint` of one of its lights' colours, unlit.
#include "style.gdshaderinc"

uniform float tone : hint_range(0.0, 3.0) = 3.0;
uniform bool tinted = false;
uniform int tint : hint_enum("Light", "Loose", "Launch", "Danger") = 0;
uniform float shade : hint_range(0.0, 1.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.45;
uniform float metallic : hint_range(0.0, 1.0) = 0.05;

void fragment() {
	ALBEDO = (tinted ? light_of(tint) : neutral(tone)) * shade * mix(1.0, 0.8, style_wet);
	ROUGHNESS = wet(roughness);
	METALLIC = metallic;
}
