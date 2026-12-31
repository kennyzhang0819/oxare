@tool
class_name Halo
extends Node3D
# The way out of a room: a great ring standing on the plane, and in it, once it is open, a veil of light to walk into. In a
# room with stars it stays dark until they are all collected. Its origin is on the ground; the way through runs along z.

signal reached

const RADIUS := 1.35
const _WIRE := 0.085
# How far its lowest point is under the ground.
const _SUNK := 0.12
const _SECONDS := 0.5

var _ring: MeshInstance3D
var _veil: MeshInstance3D
var _open := true

@onready var _zone: Area3D = $Zone
@onready var _light: OmniLight3D = $Light
@onready var _burst: GPUParticles3D = $Burst


func _ready() -> void:
	var up := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, RADIUS - _SUNK, 0))
	_ring = Made.mesh(self, Model.shared("halo ring", func(m: Model) -> void:
		var hoop := Machined.hoop(RADIUS, _WIRE, 96)
		hoop.uv.fill(Vector2.ZERO)
		m.add(hoop, Paint.POWER)), up)
	_veil = Made.mesh(self, Model.shared("halo veil", func(m: Model) -> void:
		m.add(Surf.disc(RADIUS - _WIRE * 0.5, 64), Paint.VEIL)), up, false)
	_show(1.0)
	_zone.body_entered.connect(func(_body: Node) -> void:
		_burst.restart()
		reached.emit())


func is_open() -> bool:
	return _open


func shut() -> void:
	_open = false
	_zone.monitoring = false
	_show(0)


func open() -> void:
	_open = true
	_zone.set_deferred(&"monitoring", true)
	_burst.restart()
	create_tween().tween_method(_show, 0.0, 1.0, _SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _show(share: float) -> void:
	_ring.set_instance_shader_parameter(&"reach", 1.0 if share > 0 else 0.0)
	_veil.visible = share > 0
	_veil.set_instance_shader_parameter(&"strength", share)
	_light.light_energy = 1.6 * share
