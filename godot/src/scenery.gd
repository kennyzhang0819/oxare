class_name Scenery
extends Node3D
# What every level hangs in: the sky and its light, the sun, the sea and the haze between.

const SKY_TOP := Color("448fec")
const HORIZON := Color("afcde9")
const SUN := Vector3(24, 42, 18)
# The web version's light strengths over pi, less the few percent its materials mirror away before they shade.
const SUN_LIGHT := 2.2 / PI * 0.965
const SKY_LIGHT := 0.7 / PI * 0.965
const SEA_Y := -45.0
# Distance haze: squared-exponential, so what is near stays clear and only the far reaches fade (in play, a tenth hazed
# 45 out and over a third 90 out). The editor's is lighter, to see across its whole grid.
const FOG_PLAY := 0.0075
const FOG_EDITOR := 0.0018

# The drawing layer the sun does not reach.
const SHADED := 4

var sun: DirectionalLight3D
var sea: MeshInstance3D
var environment: Environment


func _init(fog := FOG_PLAY) -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# Only the ball mirrors anything, and it has a probe of its own.
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_haze(environment, fog)
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	sun = make_sun()
	add_child(sun)
	sea = _make_sea(fog)
	add_child(sea)


# The sea rides along with the camera; its shader works in world space so nothing swims.
func follow(eye: Vector3) -> void:
	sea.position = Vector3(eye.x, SEA_Y, eye.z)


static func make_sun() -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.basis = Basis.looking_at(-SUN)
	s.light_energy = SUN_LIGHT
	s.light_cull_mask = 0xFFFFF & ~SHADED
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	s.directional_shadow_max_distance = 200
	s.directional_shadow_blend_splits = true
	s.shadow_bias = 0.04
	s.shadow_normal_bias = 1.4
	s.shadow_blur = 0.8
	return s


# Godot has no squared-exponential haze; this ramp stays within a few hundredths of it.
static func _haze(e: Environment, fog: float) -> void:
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = HORIZON
	e.fog_light_energy = 1
	e.fog_density = 1
	e.fog_sky_affect = 0
	e.fog_depth_begin = 0
	e.fog_depth_end = 1.85 / fog
	e.fog_depth_curve = 1


static var _shared: Sky
static var _grain: Texture2D


# Random numbers on a 256 x 256 grid, which the sky's and the sea's shaders blend between: red for a grid point, green
# for the one a layer of the clouds' 3D noise above it (noise.gdshaderinc).
static func grain() -> Texture2D:
	if _grain == null:
		var red := PackedFloat32Array()
		red.resize(65536)
		for i in 65536:
			var v := sin((i & 255) * 127.1 + (i >> 8) * 311.7) * 43758.5453123
			red[i] = v - floorf(v)
		var both := PackedFloat32Array()
		both.resize(131072)
		for i in 65536:
			both[2 * i] = red[i]
			both[2 * i + 1] = red[((i & 255) + 37 & 255) | (((i >> 8) + 17 & 255) << 8)]
		_grain = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RGF, both.to_byte_array()))
	return _grain


static func sky() -> Sky:
	if _shared == null:
		_shared = _make_sky()
	return _shared


# The same light with nothing but a plain colour behind, for pictures of levels and pieces.
static func studio(back: Color) -> Node3D:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = back
	e.sky = sky()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var holder := WorldEnvironment.new()
	holder.environment = e
	var out := Node3D.new()
	out.add_child(holder)
	out.add_child(make_sun())
	return out


static func _make_sky() -> Sky:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sky.gdshader")
	m.set_shader_parameter("grain", grain())
	m.set_shader_parameter("top", SKY_TOP)
	m.set_shader_parameter("horizon", HORIZON)
	m.set_shader_parameter("above", Color.WHITE)
	m.set_shader_parameter("below", Color("7ea0c8"))
	m.set_shader_parameter("fill", SKY_LIGHT)
	m.set_shader_parameter("sun", SUN.normalized())
	var s := Sky.new()
	s.sky_material = m
	# The light map never changes though the clouds do; the smallest one, refreshed a little each frame, costs nothing.
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	return s


static func _make_sea(fog: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sea.gdshader")
	m.set_shader_parameter("grain", grain())
	m.set_shader_parameter("deep", Color("2a6cb0"))
	m.set_shader_parameter("shallow", Color("3a80c4"))
	m.set_shader_parameter("sky", Color("8fb8e0"))
	m.set_shader_parameter("haze", HORIZON)
	m.set_shader_parameter("fog", fog)
	m.set_shader_parameter("sun", SUN.normalized())
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	plane.material = m
	var out := MeshInstance3D.new()
	out.mesh = plane
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.extra_cull_margin = 16384
	return out
