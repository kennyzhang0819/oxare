shader_type spatial;

// A picture recoloured in the style's neutrals, its lit parts, white in `glow`, in one of the style's lights.
#include "style.gdshaderinc"

uniform sampler2D picture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int light : hint_enum("Light", "Loose", "Launch", "Danger") = 0;
uniform float energy = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec3 lit = texture(glow, UV).rgb;
	float mask = max(lit.r, max(lit.g, lit.b));
	ALBEDO = mix(neutral(tone_of(texture(picture, UV).g)) * mix(1.0, 0.8, style_wet), light_of(light), mask);
	EMISSION = light_of(light) * mask * energy * style_glow;
	ROUGHNESS = wet(roughness);
}
