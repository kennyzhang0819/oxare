@tool
class_name Style
extends Resource
# How the whole game looks: what its pieces are painted, and the sky, light, sea and rain round them. rain.tres is the
# one in use. Pieces read their colours straight from the palette on the GPU, so turning one here recolours everything at
# once (art/shaders/style.gdshaderinc).

@export_group("Platforms")
## The tiled top and underside.
@export var deck := Color("7d828f")
## The rounded lip round it.
@export var rim := Color("5c616e")
## The dark band along the side walls.
@export var recess := Color("111318")
@export_range(0.1, 4, 0.05) var tile_size := 1.0
## Share of the tiles that are double width.
@export_range(0, 1, 0.05) var tile_doubles := 0.4
## How much the tiles' shades differ.
@export_range(0, 0.6, 0.01) var tile_contrast := 0.14
## How strongly a tile's edges catch the light.
@export_range(0, 0.4, 0.005) var tile_bevel := 0.03
## Width of the gaps between tiles.
@export_range(0, 0.2, 0.002) var seam_width := 0.022
@export_range(0, 1, 0.05) var seam_darkness := 0.6
## Lights up the gaps.
@export_range(0, 2, 0.05) var seam_glow := 0.0
@export_range(0, 1, 0.05) var deck_roughness := 0.6
## Up a side wall from its middle: where the dark band ends, where the light line ends, where the trim line ends.
@export var wall_bands := Vector3(0.15, 0.18, 0.18)
## Lights up the dark band itself.
@export_range(0, 2, 0.05) var wall_glow := 0.0

@export_group("Metals")
## The five everything standing on a platform is made of, from dark to light.
@export var black := Color("121317")
@export var iron := Color("33363f")
@export var grey := Color("646a78")
@export var steel := Color("a9afbd")
@export var white := Color("e6e9f0")
@export var glass := Color(0.62, 0.66, 0.8, 0.28)

@export_group("Light")
## Every line of light, and the goal's beam.
@export var light := Color("c6c4f4")
@export_range(0, 6, 0.1) var glow := 2.6

@export_group("Ball")
@export var ball := Color("dfe3eb")
## The band round it.
@export var ball_groove := Color("08080a")
## The line in the band.
@export var ball_light := Color("e4e6ff")
## Lights up its outline.
@export_range(0, 1, 0.05) var ball_outline := 0.0

@export_group("Sky")
@export var zenith := Color(0.16, 0.165, 0.205)
@export var horizon := Color(0.45, 0.46, 0.51)
## The horizon on the sun's side.
@export var sunward := Color(0.56, 0.555, 0.59)
## What the sea throws back up at the undersides.
@export var below := Color(0.21, 0.22, 0.26)
@export_range(0, 1, 0.01) var clouds := 0.86
@export var cloud_lit := Color(0.6, 0.61, 0.655)
@export var cloud_shade := Color(0.155, 0.16, 0.2)
@export_range(10, 120, 1) var cloud_height := 30.0

@export_group("Sun")
@export var sun_color := Color(0.82, 0.87, 1)
@export_range(0, 3, 0.01) var sun_energy := 0.3
## Degrees above the horizon, and round from straight ahead toward the right.
@export_range(2, 90, 1, "suffix:°") var sun_height := 62.0
@export_range(-180, 180, 1, "suffix:°") var sun_side := 127.0
## Degrees across: the softness of its shadows.
@export_range(0, 6, 0.1, "suffix:°") var sun_softness := 4.0
@export_range(0, 1, 0.05) var shadow_depth := 0.6
## Brightness of its disc in the sky, and of the haze round it.
@export_range(0, 20, 0.1) var sun_disc := 0.0
@export_range(0, 2, 0.01) var sun_halo := 0.02

@export_group("Air")
@export_range(0, 8, 0.01) var ambient := 1.05
## How much of the sky's own colour the ambient light keeps.
@export_range(0, 1, 0.05) var ambient_tint := 0.45
@export var haze := Color(0.42, 0.43, 0.48)
@export_range(0, 0.05, 0.0001) var haze_density := 0.0085
@export_range(0, 2, 0.01) var saturation := 0.8
@export_range(0.5, 1.5, 0.01) var contrast := 1.05
## Glow of everything bright, even below full white.
@export_range(0, 1, 0.01) var bloom := 0.04

@export_group("Sea")
@export var sea_deep := Color(0.075, 0.085, 0.105)
@export var sea_shallow := Color(0.125, 0.14, 0.165)
@export_range(0, 1, 0.01) var sea_roughness := 0.3

@export_group("Rain")
@export_range(0, 1, 0.05) var rain := 1.0
## Darkens and glosses the pieces, and gathers puddles on the decks.
@export_range(0, 1, 0.05) var wetness := 0.85


# Changes with any of its values, for the editor to see it being turned.
func fingerprint() -> int:
	var values := []
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			values.append(get(p.name))
	return values.hash()


# Paints every piece. Surroundings.wear() does the sky and the rest.
func paint() -> void:
	for key: String in ["deck", "rim", "recess", "black", "iron", "grey", "steel", "white", "glass", "light", "ball", "ball_groove", "ball_light"]:
		RenderingServer.global_shader_parameter_set("style_" + key, (get(key) as Color).srgb_to_linear())
	RenderingServer.global_shader_parameter_set(&"style_glow", glow)
	RenderingServer.global_shader_parameter_set(&"style_ball_outline", ball_outline)
	RenderingServer.global_shader_parameter_set(&"style_wet", wetness)
	RenderingServer.global_shader_parameter_set(&"style_tile", Vector4(tile_size, tile_doubles, tile_contrast, tile_bevel))
	RenderingServer.global_shader_parameter_set(&"style_seam", Vector4(seam_width, seam_darkness, seam_glow, deck_roughness))
	RenderingServer.global_shader_parameter_set(&"style_edge", Vector4(wall_bands.x, wall_bands.y, wall_bands.z, wall_glow))
