@tool
class_name Star
extends Node3D
# A star of light over its mark in the deck. The ball touches it and has it, there and then: the mark lights up, and the
# ball comes back to it when it falls. A level's Goal opens once every star in it is collected, and a Wire can carry a
# star's light on. Its origin is the middle of the mark, on the surface.

signal collected
# What a Wire carries on.
signal power_changed(level: float)

# Of the ring round its mark.
const RADIUS := 0.85
const _HIGH := 0.95
# How long its spikes are, upright and level, and how thick at the middle.
const _TALL := 0.52
const _WIDE := 0.4
const _THICK := 0.105
# Turns a second, and how far it bobs.
const _TURN := 0.22
const _BOB := 0.06

## Its colour, and its mark's.
@export var hue := Paint.Hue.LIGHT:
	set(v):
		hue = v
		if is_node_ready():
			_tint()

var power := 0.0

var _star: MeshInstance3D
var _mark: MeshInstance3D
var _wave: MeshInstance3D
var _time := 0.0

@onready var _zone: Area3D = $Zone
@onready var _light: OmniLight3D = $Light
@onready var _burst: GPUParticles3D = $Burst


func _ready() -> void:
	_mark = Made.mesh(self, Model.shared("star mark", _draw_mark))
	_star = Made.mesh(self, Model.shared("star", _draw_star), Transform3D(Basis.IDENTITY, Vector3(0, _HIGH, 0)), false)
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
	for part: MeshInstance3D in [_star, _mark]:
		part.set_instance_shader_parameter(&"hue", hue)


func _process(delta: float) -> void:
	_time += delta
	_star.rotation.y = _time * _TURN * TAU
	_star.position.y = _HIGH + _BOB * sin(_time * 2.4)


# All of it in the same moment; what follows only dies away.
func collect() -> void:
	if power:
		return
	power = 1
	_star.visible = false
	set_process(false)
	_mark.set_instance_shader_parameter(&"reach", RADIUS + 1)
	_burst.restart()
	_wave.visible = true
	collected.emit()
	power_changed.emit(power)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_light, ^"light_energy", 0.35, 0.7).from(5.0)
	t.tween_property(_wave, ^"scale", Vector3(2.6, 1, 2.6), 0.5).from(Vector3(0.5, 1, 0.5))
	t.tween_method(func(v: float) -> void: _wave.set_instance_shader_parameter(&"strength", v), 1.0, 0.0, 0.5)
	t.chain().tween_property(_wave, ^"visible", false, 0)


# Its own shape, cut from a plate and lying in a ring.
static func _draw_mark(m: Model) -> void:
	var lies := Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0))
	var ring := Surf.ring(RADIUS + 0.03, RADIUS - 0.03, 96)
	var shape := PackedVector2Array()
	for k in 8:
		shape.push_back(Vector2.from_angle(PI / 2 - k * TAU / 8) * (0.13 if k % 2 else RADIUS - 0.16))
	var cut := Surf.patch(shape)
	for s: Surf in [ring, cut]:
		s.uv.fill(Vector2.ZERO)
		m.add(s, Paint.POWER, lies)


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
