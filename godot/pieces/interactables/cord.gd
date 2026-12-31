@tool
class_name Cord
extends Node3D
# An elastic cord of light between two posts. The ball sinks into it from either side for as long as it is pushed there,
# drawn to its middle on the way, and let go is flung straight back out, the faster the further it was drawn. A ball that
# only rolls into it is caught softly. Its origin is midway between the posts, on the surface; it runs along x.

enum { FREE, DRAWN, FLUNG }

const _Y := 0.5
const _POST := 0.11
const _TALL := 1.05
# Its pull on the ball for each unit it is drawn, how it slows it on the way in, and from where on it hardly gives.
const _PULL := 4.6
const _SLOW := 3.0
const _MOST := 3.4
# Its pull to the middle for each unit beside that, and how it slows the ball that way.
const _CENTRE := 7.0
const _STEADY := 5.0
# How hard it flings, in units a second each second.
const _FLING := 150.0
# Seconds it has to be pushed into it to be flung in full, and the share of its speed it keeps when only caught.
const _MEANT := 0.4
const _KEPT := 0.4

## From post to post.
@export_range(2, 12, 0.5, "or_greater") var width := 4.0:
	set(v):
		width = v
		Made.again(self)
## Speed it flings the ball at for each unit it was drawn.
@export_range(1, 12, 0.1, "or_greater") var snap := 9.0

var _state := FREE
# The side the ball came from, how far it has drawn the cord, and the most it did.
var _side := 1.0
var _drawn := 0.0
var _most := 0.0
# How fast it came in, and for how long it has been pushed further in.
var _came := 0.0
var _pushed := 0.0
var _ball: Ball
var _halves: Array[MeshInstance3D] = []
var _hum := 0.0

@onready var _zone: Area3D = $Zone


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())
	set_process(not Engine.is_editor_hint())
	_zone.body_entered.connect(func(body: Node) -> void:
		if _ball == null:
			_ball = body)


func _physics_process(delta: float) -> void:
	if _ball == null:
		return
	var at := global_transform.affine_inverse() * _ball.global_position
	var speed := global_basis.inverse() * _ball.linear_velocity
	if _state == FREE:
		_side = signf(at.z) if at.z else 1.0
	_drawn = Ball.RADIUS - _side * at.z
	var within := absf(at.x) < width / 2 - _POST - 0.1 and at.y > -0.2 and at.y < 1.3
	match _state:
		FREE:
			if within and _drawn > 0 and _drawn < 2 * Ball.RADIUS and speed.z * _side < 0:
				_state = DRAWN
				_most = 0
				_came = -speed.z * _side
				_pushed = 0
			elif absf(at.z) > 1.2 or not within:
				if not _zone.overlaps_body(_ball):
					_ball = null
		DRAWN:
			_most = maxf(_most, _drawn)
			if _ball.throttle * (global_basis.z * _side).dot(Vector3(sin(_ball.heading), 0, cos(_ball.heading))) > 0.3:
				_pushed += delta
			var out := speed.z * _side
			if not within or _drawn < 0:
				_let_go()
			elif out > 0.25 and _drawn > 0.25:
				_state = FLUNG
			else:
				var hold := _PULL * _drawn + (40.0 * (_drawn - _MOST) if _drawn > _MOST else 0.0) - (_SLOW * out if out < 0 else 0.0)
				_ball.apply_central_force(global_basis * (_out(at) * hold - Vector3(_CENTRE * at.x + _STEADY * speed.x, 0, 0)) * _ball.mass)
		FLUNG:
			if not within or _drawn < 0:
				_let_go()
			else:
				_ball.linear_velocity -= global_basis.x * speed.x * minf(2 * _STEADY * delta, 1)
				_ball.hurry(global_basis * _out(at), global_basis.y, Vector3.ZERO, lerpf(_KEPT * _came, snap * minf(_most, _MOST), minf(_pushed / _MEANT, 1)), _FLING * delta)


func _let_go() -> void:
	_hum = minf(_most, 1.5) * 0.3
	_state = FREE
	_drawn = 0


# Where its two halves pull a ball there: between the ways to its posts from where it is drawn to, which is a radius
# behind the ball.
func _out(at: Vector3) -> Vector3:
	var back := at.z - _side * Ball.RADIUS
	var a := Vector3(-width / 2 - at.x, 0, -back).normalized()
	var b := Vector3(width / 2 - at.x, 0, -back).normalized()
	var both := a + b
	return both.normalized() if both.length() > 0.05 else Vector3(0, 0, _side)


# Its halves run from the posts to the ball, or straight across, humming a while after it has let go.
func _process(delta: float) -> void:
	_hum = move_toward(_hum, 0, delta * 0.5)
	var middle := Vector3(0, _Y, _hum * sin(Time.get_ticks_msec() * 0.075))
	if _state != FREE and _ball:
		var at := global_transform.affine_inverse() * _ball.get_global_transform_interpolated().origin
		if Ball.RADIUS - _side * at.z > 0:
			middle = Vector3(at.x, _Y, at.z - _side * Ball.RADIUS)
	_string(middle)


func _string(middle: Vector3) -> void:
	for i in 2:
		var post := Vector3((i * 2 - 1) * width / 2, _Y, 0)
		var way := middle - post
		_halves[i].transform = Transform3D(Geo.upright(way.normalized()) * Basis.from_scale(Vector3(1, way.length(), 1)), post)


func _build() -> void:
	Made.clear(self)
	Made.clear(_zone)
	_halves.clear()
	Made.mesh(self, Model.shared("cord posts %s" % width, _draw))
	for i in 2:
		_halves.append(Made.mesh(self, Model.shared("cord", func(m: Model) -> void:
			for y: float in [-0.13, 0.0, 0.13]:
				m.add(Surf.cylinder(0.02, 1, 8), Paint.LIGHT, Transform3D(Basis.IDENTITY, Vector3(y, 0.5, 0)))), Transform3D.IDENTITY, false))
	_string(Vector3(0, _Y, 0))
	Made.shape(_zone, Made.box(Vector3(width, 1.4, 2 * _MOST + 2)), Transform3D(Basis.IDENTITY, Vector3(0, 0.7, 0)))
	var body: StaticBody3D = $Posts
	Made.clear(body)
	for side: float in [-1.0, 1.0]:
		Made.shape(body, Made.cylinder(_POST, _TALL), Transform3D(Basis.IDENTITY, Vector3(side * (width / 2 + _POST), _TALL / 2, 0)))


func _draw(m: Model) -> void:
	for side: float in [-1.0, 1.0]:
		m.frame = Transform3D(Basis.IDENTITY, Vector3(side * (width / 2 + _POST), 0, 0))
		m.add(Surf.drum(0.24, 0, Machined.FOOT, 0.025, 32), Paint.BLACK)
		m.add(Surf.cylinder(_POST * 0.55, _TALL, 20), Paint.WHITE, Transform3D(Basis.IDENTITY, Vector3(0, _TALL / 2, 0)))
		m.add(Machined.coil(_POST + 0.02, 0.022, _Y - 0.2, _Y + 0.2, 6), Paint.WHITE)
		m.add(Surf.drum(_POST + 0.03, _TALL, _TALL + 0.06, 0.02, 32), Paint.BLACK)
