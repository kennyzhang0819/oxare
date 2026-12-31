@tool
class_name Surroundings
extends Node3D
# What every level hangs in: the sky and its light, the sun, the sea, the haze between, the low cloud and the rain. wear() dresses it, and
# every piece, in the game's Style. In the editor each Level shows itself in one of these.

# How deep the cloud deck is.
const _CLOUD_DEPTH := 38.0
# How far over the eye the rain starts.
const _RAIN_UP := 11.0

@export var style: Style = preload("res://styles/rain.tres"):
	set(v):
		style = v
		if is_node_ready():
			wear()

# The style as it was when last worn.
var _worn := 0

@onready var _environment: Environment = $Environment.environment
@onready var _sun: DirectionalLight3D = $Sun
@onready var _sea: MeshInstance3D = $Sea
@onready var _plane: MeshInstance3D = $Plane
@onready var _mist: MeshInstance3D = $Mist
@onready var _motes: GPUParticles3D = $Motes
@onready var _rain: GPUParticles3D = $Rain
@onready var _roof: GPUParticlesCollisionHeightField3D = $Rain/Roof


func _ready() -> void:
	if not Engine.is_editor_hint():
		Settings.changed.connect(_set_quality)
		_set_quality()
	wear()


func _set_quality() -> void:
	Quality.apply(Settings.quality, get_viewport(), _environment, _sun, _environment.sky.sky_material, _mist.mesh.surface_get_material(0))
	_set_mirrors()
	_set_rain()
	_set_motes()


# Wet decks mirror what stands on them.
func _set_mirrors() -> void:
	_environment.ssr_enabled = (style.wetness > 0 or style.plane) and (Engine.is_editor_hint() or Settings.quality > Quality.LOW)


# The sea, the plane and the rain ride along with whatever camera is looking.
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		# Turned in the inspector, a style tells nobody.
		if style.fingerprint() != _worn:
			wear()
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.get_camera_transform()
	for wide: Node3D in [_sea, _plane]:
		wide.global_position = Vector3(eye.origin.x, wide.global_position.y, eye.origin.z)
	var ahead := -eye.basis.z * 6
	_motes.global_position = eye.origin + ahead
	_rain.global_position = eye.origin + Vector3(ahead.x, _RAIN_UP, ahead.z)


func wear() -> void:
	_worn = style.fingerprint()
	style.paint()
	var s := style
	_sun.basis = Basis(Vector3.UP, deg_to_rad(180 - s.sun_side)) * Basis(Vector3.RIGHT, -deg_to_rad(s.sun_height))
	_sun.light_color = s.sun_color
	_sun.light_energy = s.sun_energy
	_sun.light_angular_distance = s.sun_softness
	_sun.shadow_opacity = s.shadow_depth
	# A sun spread behind cloud leaves no sharp glint.
	_sun.light_specular = clampf(1 - s.sun_softness / 5, 0.25, 1) * s.sun_glint

	var e := _environment
	e.ambient_light_energy = s.ambient
	e.fog_light_color = s.haze
	e.fog_density = s.haze_density
	e.fog_sun_scatter = s.sun_halo * 0.5
	e.glow_bloom = s.bloom
	e.adjustment_enabled = s.saturation != 1 or s.contrast != 1
	e.adjustment_saturation = s.saturation
	e.adjustment_contrast = s.contrast
	_set_mirrors()

	var sky: ShaderMaterial = e.sky.sky_material
	for key: String in ["zenith", "horizon", "sunward", "haze", "below", "cloud_lit", "cloud_shade", "sun_disc", "sun_halo"]:
		sky.set_shader_parameter(key, s.get(key))
	sky.set_shader_parameter(&"cloud_amount", s.clouds)
	sky.set_shader_parameter(&"cloud_y", s.cloud_height)
	sky.set_shader_parameter(&"cloud_deep", _CLOUD_DEPTH)
	sky.set_shader_parameter(&"banks", s.banks)
	sky.set_shader_parameter(&"tint", s.ambient_tint)

	_sea.visible = not s.plane
	_plane.visible = s.plane
	var sea: ShaderMaterial = _sea.mesh.surface_get_material(0)
	var plane: ShaderMaterial = _plane.mesh.surface_get_material(0)
	plane.set_shader_parameter(&"color", s.plane_color)
	plane.set_shader_parameter(&"line", s.plane_line)
	plane.set_shader_parameter(&"mirror", s.plane_mirror)
	sea.set_shader_parameter(&"deep", s.sea_deep)
	sea.set_shader_parameter(&"shallow", s.sea_shallow)
	sea.set_shader_parameter(&"roughness", s.sea_roughness)
	_mist.visible = s.plane and s.mist > 0
	var mist: ShaderMaterial = _mist.mesh.surface_get_material(0)
	mist.set_shader_parameter(&"amount", s.mist)
	mist.set_shader_parameter(&"high", s.mist_height)
	mist.set_shader_parameter(&"lit", s.mist_lit)
	mist.set_shader_parameter(&"shade", s.mist_shade)
	for wide: ShaderMaterial in [sea, plane, mist]:
		wide.set_shader_parameter(&"cloud_amount", s.clouds)
		wide.set_shader_parameter(&"haze", s.haze)
		wide.set_shader_parameter(&"haze_density", s.haze_density)
		wide.set_shader_parameter(&"sun_color", s.sun_color)
		wide.set_shader_parameter(&"to_sun", _sun.basis.z)
		wide.set_shader_parameter(&"sun_halo", s.sun_halo)

	_set_rain()
	_set_motes()


func _set_motes() -> void:
	_motes.visible = style.motes > 0 and not Engine.is_editor_hint()
	_motes.emitting = _motes.visible
	if _motes.visible:
		_motes.amount_ratio = style.motes * Quality.particles(Settings.quality)


func _set_rain() -> void:
	_rain.visible = style.rain > 0 and not Engine.is_editor_hint()
	_rain.emitting = _rain.visible
	if _rain.visible:
		_rain.amount_ratio = style.rain * Quality.particles(Settings.quality)
		# What rain lands on is drawn afresh from above as it moves along.
		_roof.visible = Settings.quality > Quality.LOW
