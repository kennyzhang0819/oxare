@tool
class_name Bumper
extends AnimatableBody3D
# A coil spring on a black foot, under a spoked wheel, that throws the ball straight back off its side.

const RADIUS := 1.0
const HEIGHT := 1.0
const FEEL: Feel = preload("res://ball/feel.tres")
const _MIDDLE := 0.5

var _spring: MeshInstance3D
var _squash: Tween

@onready var _sparks: GPUParticles3D = $Sparks


func _ready() -> void:
	Made.mesh(self, Model.shared("bumper", _draw))
	_spring = Made.mesh(self, Model.shared("bumper spring", _draw_spring))
	Made.shape(self, Made.cylinder(RADIUS, HEIGHT, 0.08), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT / 2, 0)))


static func _draw(m: Model) -> void:
	m.add(Surf.drum(RADIUS, 0, Machined.FOOT, 0.025), Paint.BLACK)
	m.add(Surf.drum(0.4, Machined.FOOT, HEIGHT * 0.7, 0.03), Paint.BLACK)
	m.add(Surf.ring(0.62, 0.575, 64), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, Machined.FOOT + Paint.OFF, 0)))


# The coil and the wheel on it, squashed as one when it is hit.
static func _draw_spring(m: Model) -> void:
	m.add(Machined.coil(RADIUS - 0.06, 0.05, Machined.FOOT, HEIGHT - 0.07, 5), Paint.WHITE)
	Machined.wheel(m, RADIUS, HEIGHT - 0.045, 0.34)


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
		_spring.scale = Vector3(1.04, 0.72, 1.04)
		_squash = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_squash.tween_property(_spring, ^"scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
