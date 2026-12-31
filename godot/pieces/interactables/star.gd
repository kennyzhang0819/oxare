@tool
class_name Star
extends Node3D
# A star of light, glinting as it turns. The ball touches it and has it, there and then, and comes back to it when it
# falls. A level's Goal opens once every star in it is collected, and a Wire can carry a star's light on. Its origin is on
# the surface it hangs over.

signal collected
# What a Wire carries on.
signal power_changed(level: float)

const _HIGH := 0.95
# How long its spikes are, upright and level, and how thick at the middle.
const _TALL := 0.52
const _WIDE := 0.4
const _THICK := 0.105
# Turns a second, and how far it bobs.
const _TURN := 0.22
const _BOB := 0.06
# Across the glare round it.
const _GLARE := 1.9

## Its colour.
@export var hue := Paint.Hue.LIGHT:
	set(v):
		hue = v
		if is_node_ready():
			_tint()

var power := 0.0

var _star: MeshInstance3D
var _flare: MeshInstance3D
var _wave: MeshInstance3D
var _time := 0.0

@onready var _zone: Area3D = $Zone
@onready var _light: OmniLight3D = $Light
@onready var _burst: GPUParticles3D = $Burst
@onready var _glints: GPUParticles3D = $Glints


func _ready() -> void:
	_star = Made.mesh(self, Model.shared("star", _draw_star), Transform3D(Basis.IDENTITY, Vector3(0, _HIGH, 0)), false)
	_flare = Made.mesh(self, Model.shared("star flare", func(m: Model) -> void:
		m.add(Surf.disc(_GLARE / 2, 12), Paint.FLARE)), Transform3D(Basis.IDENTITY, Vector3(0, _HIGH, 0)), false)
	_wave = Made.mesh(self, Model.shared("star wave", func(m: Model) -> void:
		m.add(Surf.ring(1, 0.9, 64), Paint.WAVE, Transform3D(Surf.FLAT, Vector3(0, 0.03, 0)))), Transform3D.IDENTITY, false)
	_wave.visible = false
	_tint()
	set_process(not Engine.is_editor_hint())
	_zone.body_entered.connect(func(body: Node3D) -> void:
		collect()
		# Not where something will have carried it off. On foot there is no falling, and a mark can be somewhere shut.
		if body is Ball and not Mover.carries(self):
			body.come_back_to(global_position + Vector3.UP * (Ball.RADIUS + 0.3)))


func _tint() -> void:
	for part: GeometryInstance3D in [_star, _flare, _glints]:
		part.set_instance_shader_parameter(&"hue", hue)


func _process(delta: float) -> void:
	_time += delta
	_star.rotation.y = _time * _TURN * TAU
	_star.position.y = _HIGH + _BOB * sin(_time * 2.4)
	_flare.position.y = _star.position.y


# All of it in the same moment; what follows only dies away.
func collect() -> void:
	if power:
		return
	power = 1
	_star.visible = false
	_flare.visible = false
	_glints.emitting = false
	set_process(false)
	_burst.restart()
	_wave.visible = true
	collected.emit()
	power_changed.emit(power)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_light, ^"light_energy", 0.0, 0.9).from(5.0)
	t.tween_property(_wave, ^"scale", Vector3(2.6, 1, 2.6), 0.5).from(Vector3(0.5, 1, 0.5))
	t.tween_method(func(v: float) -> void: _wave.set_instance_shader_parameter(&"strength", v), 1.0, 0.0, 0.5)
	t.chain().tween_property(_wave, ^"visible", false, 0)


# Three pairs of spikes, one along each axis.
static func _draw_star(m: Model) -> void:
	for along: Vector3 in [Vector3(0, _TALL, 0), Vector3(_WIDE, 0, 0), Vector3(0, 0, _WIDE)]:
		var across := Vector3(along.y, along.z, along.x).normalized() * _THICK
		m.add(_spikes(along, across, along.cross(across).normalized() * _THICK), Paint.STAR)


# Eight flat faces between the ends of three crossing lines.
static func _spikes(a: Vector3, b: Vector3, c: Vector3) -> Surf:
	var out := Surf.new()
	for k in 8:
		var p := a * (1 if k & 1 else -1)
		var q := b * (1 if k & 2 else -1)
		var r := c * (1 if k & 4 else -1)
		var n := (q - p).cross(r - p).normalized()
		if n.dot(p) < 0:
			out.tri(out.vert(p, -n), out.vert(q, -n), out.vert(r, -n))
		else:
			out.tri(out.vert(p, n), out.vert(r, n), out.vert(q, n))
	return out
