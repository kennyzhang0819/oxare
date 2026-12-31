@tool
class_name Pendulum
extends AnimatableBody3D
# A coil spring between two spoked wheels, swinging across the lane on a rod from a slim arch. It knocks the ball away. Its origin is on
# the surface, midway between the posts; the lane runs along z.

const DISC := 0.8
const _THICK := 0.5
const _CLEAR := 0.1
const _BAR := 0.34
const _KICK := 1.0

## Between the posts.
@export_range(3, 24, 0.5, "or_greater") var width := 8.0:
	set(v):
		width = v
		Made.again(self)
@export_range(2.5, 14, 0.5, "or_greater") var height := 5.0:
	set(v):
		height = maxf(v, 2 * DISC + 0.6)
		Made.again(self)
## Degrees it swings out to either side.
@export_range(5, 85, 1, "suffix:°") var swing := 42.0:
	set(v):
		swing = v
		Made.again(self)
## Seconds there and back.
@export_range(1, 12, 0.1, "or_greater", "suffix:s") var period := 3.0
## Seconds into its swing it begins.
@export_range(0, 12, 0.1, "or_greater", "suffix:s") var head_start := 0.0

var _time := 0.0
var _was: Vector3
var _velocity: Vector3

@onready var _arm: AnimatableBody3D = $Arm


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())
	_time = head_start
	_was = _disc()


func _physics_process(delta: float) -> void:
	_time += delta
	_arm.rotation.z = deg_to_rad(swing) * sin(TAU * _time / period)
	_velocity = (_disc() - _was) / delta
	_was = _disc()


# From the pivot to the disc's middle.
func _drop() -> float:
	return height - _BAR / 2 - DISC - _CLEAR


func _disc() -> Vector3:
	return _arm.global_transform * Vector3(0, -_drop(), 0)


func _build() -> void:
	Made.clear(self)
	Made.clear(_arm)
	_arm.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(swing) if Engine.is_editor_hint() else 0.0), Vector3(0, height - _BAR / 2, 0))
	Made.mesh(self, Model.shared("pendulum arch %s %s" % [width, height], _draw_arch))
	for side: float in [-1.0, 1.0]:
		Made.shape(self, Made.box(Vector3(_BAR, height, _BAR), 0.05), Transform3D(Basis.IDENTITY, Vector3(side * (width + _BAR) / 2, height / 2, 0)))
	Made.shape(self, Made.box(Vector3(width, _BAR, _BAR), 0.05), Transform3D(Basis.IDENTITY, Vector3(0, height - _BAR / 2, 0)))
	Made.mesh(_arm, Model.shared("pendulum arm %s" % height, _draw_arm))
	var lying := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -_drop(), 0))
	Made.shape(_arm, Made.cylinder(DISC, _THICK, 0.06), lying)
	Made.shape(_arm, Made.cylinder(0.07, _drop()), Transform3D(Basis.IDENTITY, Vector3(0, -_drop() / 2, 0)))


func _draw_arch(m: Model) -> void:
	var bend := 0.35
	var x := (width + _BAR) / 2
	var top := height - _BAR / 2
	var line := PackedVector3Array([Vector3(-x, 0.06, 0)])
	for k in 9:
		line.push_back(Vector3(-x + bend, top - bend, 0) + Vector3(-cos(PI / 2 * k / 8), sin(PI / 2 * k / 8), 0) * bend)
	for k in 9:
		line.push_back(Vector3(x - bend, top - bend, 0) + Vector3(sin(PI / 2 * k / 8), cos(PI / 2 * k / 8), 0) * bend)
	line.push_back(Vector3(x, 0.06, 0))
	Machined.strut(m, line, Vector2(_BAR, _BAR), Vector3.BACK)


func _draw_arm(m: Model) -> void:
	var lying := Basis(Vector3.RIGHT, PI / 2)
	m.add(Machined.rod_between(Vector3.ZERO, Vector3(0, -_drop(), 0), 0.05, 16), Paint.IRON)
	m.add(Surf.cylinder(0.14, _BAR + 0.16, 32), Paint.BLACK, Transform3D(lying))
	m.frame = Transform3D(lying, Vector3(0, -_drop(), 0))
	m.add(Machined.coil(DISC - 0.05, 0.045, -_THICK / 2 + 0.05, _THICK / 2 - 0.05, 3), Paint.IRON)
	m.add(Surf.cylinder(0.16, _THICK, 32), Paint.BLACK)
	for s: float in [-1.0, 1.0]:
		Machined.wheel(m, DISC, s * (_THICK / 2 - 0.045), 0.26, false)


# Off its rim the ball goes straight out from its middle, off its flat sides straight along the lane; never down.
func struck_by(ball: Ball) -> void:
	var off := _arm.global_transform.affine_inverse() * ball.global_position + Vector3(0, _drop(), 0)
	var out := Vector3(off.x, off.y, 0) if Vector2(off.x, off.y).length() > DISC else Vector3(0, 0, off.z)
	if off.length() > DISC + Ball.RADIUS + 0.2:
		return
	out = _arm.global_basis * out.normalized()
	out.y = maxf(out.y, 0)
	ball.throw(out.normalized(), _velocity, Ball.FEEL.bumper_bounce, _KICK)
