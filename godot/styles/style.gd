@tool
class_name Style
extends Resource
# How a level looks: what its pieces are painted, and the sky, light, sea and weather round them. Each file in styles/ is
# one; a Level wears the one it is given. Pieces read their colours straight from the palette on the GPU, so wearing a
# style recolours everything at once (art/shaders/style.gdshaderinc).

enum Weather { NONE, RAIN, SNOW, EMBERS }

@export var title := ""

@export_group("Platforms")
## The tiled top and underside.
@export var deck := Color("e9eef3")
## The rounded lip round it.
@export var rim := Color("e9eef3")
## The dark band along the side walls.
@export var recess := Color("343b43")
@export_range(0.1, 4, 0.05) var tile_size := 0.25
## Share of the tiles that are double width.
@export_range(0, 1, 0.05) var tile_doubles := 0.35
## How much the tiles' shades differ.
@export_range(0, 0.6, 0.01) var tile_contrast := 0.09
## How strongly a tile's edges catch the light.
@export_range(0, 0.4, 0.005) var tile_bevel := 0.055
## Width of the gaps between tiles.
@export_range(0, 0.2, 0.002) var seam_width := 0.0
@export_range(0, 1, 0.05) var seam_darkness := 0.0
## Lights up the gaps in the main light's colour.
@export_range(0, 2, 0.05) var seam_glow := 0.0
@export_range(0, 1, 0.05) var deck_roughness := 0.75
## Up a side wall from its middle: where the dark band ends, where the light line ends, where the trim line ends.
@export var wall_bands := Vector3(0.12, 0.17, 0.22)
## Lights up the dark band itself.
@export_range(0, 2, 0.05) var wall_glow := 0.0

@export_group("Pieces")
## The four neutrals everything standing on a platform is painted in.
@export var body := Color("e9eef3")
@export var trim := Color("b4bdc5")
@export var panel := Color("5f6975")
@export var dark := Color("343b43")
@export var glass := Color(0.353, 0.824, 0.902, 0.4)

@export_group("Lights")
## Strips on what stays put, the platforms' side lines, and the goal's beam.
@export var light := Color("2fe6ff")
## Strips on what moves or can be shoved.
@export var loose := Color("3fe87a")
## Kickers, jump pads and treadmills.
@export var launch := Color("ff7a2e")
## Bumpers, magnets and beans.
@export var danger := Color("ff2b2b")
@export_range(0, 6, 0.1) var glow := 2.2

@export_group("Ball")
@export var ball := Color("417ee8")
@export var ball_groove := Color("143584")
@export var ball_light := Color("2fd9f2")
## Lights up its outline, for a dark ball in a dark world.
@export_range(0, 1, 0.05) var ball_outline := 0.0

@export_group("Sky")
@export var zenith := Color(0.2, 0.5, 0.9)
@export var horizon := Color(0.69, 0.82, 0.93)
## The horizon on the sun's side.
@export var sunward := Color(0.8, 0.87, 0.93)
## What the sea throws back up at the undersides.
@export var below := Color(0.36, 0.52, 0.72)
@export_range(0, 1, 0.01) var clouds := 0.5
@export var cloud_lit := Color(1, 0.99, 0.97)
@export var cloud_shade := Color(0.72, 0.78, 0.88)
@export_range(10, 120, 1) var cloud_height := 40.0
@export_range(0, 1, 0.05) var stars := 0.0

@export_group("Sun")
@export var sun_color := Color(1, 0.95, 0.86)
@export_range(0, 3, 0.01) var sun_energy := 0.8
## Degrees above the horizon, and round from straight ahead toward the right.
@export_range(2, 90, 1, "suffix:°") var sun_height := 54.0
@export_range(-180, 180, 1, "suffix:°") var sun_side := 127.0
## Degrees across: the softness of its shadows.
@export_range(0, 6, 0.1, "suffix:°") var sun_softness := 0.0
@export_range(0, 1, 0.05) var shadow_depth := 1.0
## Brightness of its disc in the sky, and of the haze round it.
@export_range(0, 20, 0.1) var sun_disc := 6.0
@export_range(0, 2, 0.01) var sun_halo := 0.18

@export_group("Air")
@export_range(0, 8, 0.01) var ambient := 0.45
## How much of the sky's own colour the ambient light keeps.
@export_range(0, 1, 0.05) var ambient_tint := 0.5
@export var haze := Color(0.69, 0.82, 0.93)
@export_range(0, 0.05, 0.0001) var haze_density := 0.0032
@export_range(0, 2, 0.01) var saturation := 1.0
@export_range(0.5, 1.5, 0.01) var contrast := 1.0
## Glow of everything bright, even below full white.
@export_range(0, 1, 0.01) var bloom := 0.0

@export_group("Sea")
@export var sea_deep := Color(0.1, 0.36, 0.66)
@export var sea_shallow := Color(0.18, 0.47, 0.76)
@export_range(0, 1, 0.01) var sea_roughness := 0.16
## Turns it to dark crust with cracks glowing in the launchers' colour.
@export_range(0, 4, 0.05) var sea_molten := 0.0

@export_group("Weather")
@export var weather := Weather.NONE
@export_range(0, 1, 0.05) var weather_amount := 1.0
## Darkens and glosses the pieces, and gathers puddles on the decks.
@export_range(0, 1, 0.05) var wetness := 0.0

# The one being worn, for what can't read the palette on the GPU.
static var worn: Style


# Every style there is, by file name.
static func all() -> Array[Style]:
	var out: Array[Style] = []
	for file in ResourceLoader.list_directory("res://styles"):
		if file.get_extension() == "tres":
			out.append(load("res://styles/" + file))
	return out


# Changes with any of its values, for the editor to see it being turned.
func fingerprint() -> int:
	var values := []
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			values.append(get(p.name))
	return values.hash()


# Paints every piece. Surroundings.wear() does the sky and the rest.
func paint() -> void:
	worn = self
	for key: String in ["deck", "rim", "recess", "body", "trim", "panel", "dark", "light", "loose", "launch", "danger", "glass", "ball", "ball_groove", "ball_light"]:
		RenderingServer.global_shader_parameter_set("style_" + key, (get(key) as Color).srgb_to_linear())
	RenderingServer.global_shader_parameter_set(&"style_glow", glow)
	RenderingServer.global_shader_parameter_set(&"style_ball_outline", ball_outline)
	RenderingServer.global_shader_parameter_set(&"style_wet", wetness)
	RenderingServer.global_shader_parameter_set(&"style_tile", Vector4(tile_size, tile_doubles, tile_contrast, tile_bevel))
	RenderingServer.global_shader_parameter_set(&"style_seam", Vector4(seam_width, seam_darkness, seam_glow, deck_roughness))
	RenderingServer.global_shader_parameter_set(&"style_edge", Vector4(wall_bands.x, wall_bands.y, wall_bands.z, wall_glow))
