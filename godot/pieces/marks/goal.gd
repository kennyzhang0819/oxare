@tool
class_name Goal
extends AnimatableBody3D
# The end of the level: a black disc in a steel ring, and over it hoops hanging one above the other in a tall beam of light.
# Touching the beam anywhere along its height wins, in the air or not. In a level with stars it lies dark until they are
# all collected.

signal reached

const RADIUS := 1.0
const _DISC := 0.1
const _BEAM := 20.0
const _HOOPS := 4

var _light: MeshInstance3D
var _hoops: MeshInstance3D
var _ring: MeshInstance3D

@onready var _beam: Area3D = $Beam
@onready var _burst: GPUParticles3D = $Burst


func _ready() -> void:
	Made.mesh(self, Model.shared("goal", _draw))
	_ring = Made.mesh(self, Model.shared("goal ring", func(m: Model) -> void: m.add(_level(Surf.ring(0.92, 0.88, 64)), Paint.POWER, Transform3D(Surf.FLAT, Vector3(0, _DISC + Paint.OFF, 0)))))
	_hoops = Made.mesh(self, Model.shared("goal hoops", _draw_hoops))
	_light = Made.mesh(self, Model.shared("goal beam", _draw_beam), Transform3D.IDENTITY, false)
	_ring.set_instance_shader_parameter(&"reach", 1.0)
	Made.shape(self, Made.surface(Geo.torus(RADIUS + 0.06, 0.07)), Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)))
	_beam.body_entered.connect(func(body: Node) -> void:
		if body is Ball:
			_burst.restart()
			reached.emit())


# Dark, its hoops down, until open().
func shut() -> void:
	_beam.monitoring = false
	_light.visible = false
	_ring.set_instance_shader_parameter(&"reach", 0.0)
	_hoops.scale.y = 0.06


func is_open() -> bool:
	return _light.visible


func open() -> void:
	_light.visible = true
	_ring.set_instance_shader_parameter(&"reach", 1.0)
	_burst.restart()
	_beam.set_deferred(&"monitoring", true)
	var t := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(_light, ^"scale:y", 1.0, 0.9).from(0.01).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_hoops, ^"scale:y", 1.0, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# The same shape, all of it lit at once.
static func _level(s: Surf) -> Surf:
	s.uv.fill(Vector2.ZERO)
	return s


static func _draw(m: Model) -> void:
	m.put(Surf.cylinder(RADIUS, _DISC, 64), Paint.BLACK, Vector3(0, _DISC / 2, 0))
	m.put(Surf.smooth(Geo.torus(RADIUS + 0.06, 0.07)), Paint.WHITE, Vector3(0, 0.08, 0))


static func _draw_hoops(m: Model) -> void:
	for k in _HOOPS:
		var hoop := Surf.smooth(Geo.torus(RADIUS + 0.06 - 0.12 * k, 0.03, 8, 64))
		hoop.uv.fill(Vector2(k, 0))
		m.put(hoop, Paint.HOVER, Vector3(0, 0.75 + 0.62 * k, 0))


static func _draw_beam(m: Model) -> void:
	for k: float in [0.7, 0.3]:
		m.put(Surf.tube_side(RADIUS * k, _BEAM, 32), Paint.BEAM, Vector3(0, _BEAM / 2, 0))
