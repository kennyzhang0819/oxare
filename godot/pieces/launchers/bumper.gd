@tool
class_name Bumper
extends AnimatableBody3D
# A thick rubber tyre held round a steel pin that throws the ball straight back off its side.

const RADIUS := 1.0
const HEIGHT := 1.0
const FEEL: Feel = preload("res://ball/feel.tres")
const _TYRE := 0.33
const _MIDDLE := 0.5

var _tyre: MeshInstance3D
var _squash: Tween

@onready var _sparks: GPUParticles3D = $Sparks


func _ready() -> void:
	Made.mesh(self, Model.shared("bumper", _draw))
	_tyre = Made.mesh(self, Model.shared("bumper tyre", func(m: Model) -> void: m.add(Surf.smooth(Geo.torus(RADIUS - _TYRE, _TYRE, 24, 64)), Paint.RUBBER)), Transform3D(Basis.IDENTITY, Vector3(0, _MIDDLE, 0)))
	Made.shape(self, Made.hull(Geo.torus(RADIUS - _TYRE, _TYRE, 16, 48).pos), Transform3D(Basis.IDENTITY, Vector3(0, _MIDDLE, 0)))
	Made.shape(self, Made.cylinder(0.3, HEIGHT + 0.08), Transform3D(Basis.IDENTITY, Vector3(0, (HEIGHT + 0.08) / 2, 0)))


static func _draw(m: Model) -> void:
	m.add(Surf.drum(0.46, 0, 0.06, 0.02), Paint.BLACK)
	m.add(Surf.cylinder(0.15, HEIGHT, 32), Paint.WHITE, Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT / 2, 0)))
	m.add(Surf.drum(0.3, HEIGHT, HEIGHT + 0.08, 0.025), Paint.WHITE)
	m.put(Surf.smooth(Geo.torus(RADIUS - 2 * _TYRE - 0.01, 0.022, 8, 48)), Paint.LIGHT, Vector3(0, _MIDDLE, 0))
	for k in 3:
		m.add(Surf.cylinder(0.035, RADIUS - _TYRE, 10), Paint.WHITE, Transform3D(Basis(Vector3.UP, k * TAU / 3) * Surf.ALONG_X, Basis(Vector3.UP, k * TAU / 3) * Vector3((RADIUS - _TYRE) / 2, 0, 0) + Vector3(0, _MIDDLE, 0)))


func struck_by(ball: Ball) -> void:
	var at := global_transform.affine_inverse() * ball.global_position
	if at.y < 0 or at.y > HEIGHT:
		return
	var out := (global_basis * Vector3(at.x, 0, at.z)).normalized()
	if ball.throw(out, Vector3.ZERO, FEEL.bumper_bounce, FEEL.bumper_kick):
		_sparks.global_transform = Transform3D(Basis.looking_at(out, global_basis.y), global_position + out * RADIUS + global_basis.y * _MIDDLE)
		_sparks.restart()
		if _squash:
			_squash.kill()
		_tyre.scale = Vector3(1.1, 0.8, 1.1)
		_squash = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_squash.tween_property(_tyre, ^"scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
