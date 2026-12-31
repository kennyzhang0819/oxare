@tool
class_name Crane
extends Machine
# A magnet on a rail overhead. With light it waits over a ring in the deck, and the ball that rolls into that is lifted,
# carried along the rail and set down at its far end; then it goes back for the next. Its origin is the middle of the ring.

enum { WAITING, BUSY }

const RADIUS := 1.0
const _HEAD := 0.5
# How high the magnet hangs while it waits, and how far over the ball's middle it holds it.
const _LOW := 2.4
const _GRIP := 0.68
const _DROP := 0.9
const _HOIST := 5.0
const _TRAVEL := 6.5

## Where it sets the ball down, from here.
@export var to := Vector3(0, 0, -14):
	set(v):
		to = v
		Made.again(self)
## How high the rail is over the higher end.
@export_range(3, 20, 0.5, "or_greater") var height := 5.5:
	set(v):
		height = v
		Made.again(self)
## How far to the right of the ring its masts stand.
@export_range(-10, 10, 0.5) var masts := 3.0:
	set(v):
		masts = v
		Made.again(self)

var _state := WAITING
var _held: Ball
var _was: Vector3
var _ring: MeshInstance3D
var _cable: MeshInstance3D
var _reach := 0.0

@onready var _zone: Area3D = $Zone
@onready var _head: Node3D = $Head


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(delta: float) -> void:
	_reach = move_toward(_reach, 2.0 * power, 3 * delta)
	_ring.set_instance_shader_parameter(&"reach", _reach)
	var at := _head.global_position
	if _held and _held.global_position.distance_to(at) > _LOW:
		# It has gone back to its last star.
		_held = null
	if _held:
		_held.hold(at + Vector3.DOWN * _GRIP, (at - _was) / delta)
	_was = at
	_cable.position = Vector3(_head.position.x, _top(), _head.position.z)
	_cable.scale.y = maxf(_top() - _head.position.y - 0.1, 0.01)
	if _state == WAITING and power >= 1 and _reach > 1:
		for ball: Ball in _zone.get_overlapping_bodies():
			_carry(ball)


func _top() -> float:
	return maxf(to.y, 0) + height


func _carry(ball: Ball) -> void:
	_state = BUSY
	var up := _top() - _DROP
	var over := Vector3(to.x, up, to.z)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	t.tween_property(_head, ^"position:y", Ball.RADIUS + _GRIP + 0.1, 0.3)
	t.tween_callback(func() -> void: _held = ball)
	t.tween_property(_head, ^"position:y", up, (up - 1) / _HOIST)
	t.tween_property(_head, ^"position", over, maxf(Vector2(to.x, to.z).length() / _TRAVEL, 0.05))
	t.tween_property(_head, ^"position:y", to.y + Ball.RADIUS + _GRIP + 0.1, (up - to.y) / _HOIST)
	t.tween_callback(func() -> void: _held = null)
	t.tween_property(_head, ^"position:y", up, 1.2).set_delay(0.4)
	t.tween_property(_head, ^"position", Vector3(0, up, 0), maxf(Vector2(to.x, to.z).length() / _TRAVEL, 0.05))
	t.tween_property(_head, ^"position:y", _LOW, 1.0)
	t.tween_callback(func() -> void: _state = WAITING)


func _build() -> void:
	Made.clear(self)
	Made.clear(_head)
	_head.position = Vector3(0, _LOW, 0)
	_ring = Made.mesh(self, Model.shared("crane ring", func(m: Model) -> void:
		for r: float in [RADIUS, RADIUS * 0.62]:
			var ring := Surf.ring(r + 0.03, r - 0.03, 64)
			ring.uv.fill(Vector2(RADIUS - r, 0))
			m.add(ring, Paint.POWER, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))))
	Made.mesh(self, Model.shared("crane %s %s %s" % [to, height, masts], _draw))
	_cable = Made.mesh(self, Model.shared("crane cable", func(m: Model) -> void:
		m.add(Surf.cylinder(0.03, 1, 8), Paint.WHITE, Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)))), Transform3D(Basis.IDENTITY, Vector3(0, _top(), 0)))
	_cable.scale.y = _top() - _LOW
	Made.mesh(_head, Model.shared("crane head", func(m: Model) -> void:
		Machined.wheel(m, _HEAD, -0.06, 0.2)
		m.add(Machined.coil(_HEAD * 0.55, 0.035, -0.02, 0.26, 4), Paint.WHITE)
		m.add(Surf.drum(0.12, -0.05, 0.36, 0.03, 32), Paint.BLACK)))


# The rail, dark like all that only holds things up, on a mast by either end.
func _draw(m: Model) -> void:
	var y := _top() + 0.3
	var way := Vector3(to.x, 0, to.z)
	var along := way.normalized() if way.length() > 0.1 else Vector3.FORWARD
	var side := along.cross(Vector3.UP)
	Machined.strut(m, PackedVector3Array([-along * 1.2 + Vector3(0, y, 0), way / 2 + Vector3(0, y, 0), way + along * 1.2 + Vector3(0, y, 0)]), Vector2(0.44, 0.44), side)
	for foot: Vector3 in [Vector3.ZERO, to] if way.length() > 2 else [Vector3.ZERO]:
		var base := foot + side * masts
		var top := Vector3(foot.x, y, foot.z)
		var line := PackedVector3Array([base + Vector3(0, 0.05, 0), Vector3(base.x, y - 0.8, base.z)])
		for k in range(1, 9):
			var a := PI / 2 * k / 8
			line.push_back(Vector3(base.x, y - 0.8, base.z) - side * signf(masts) * 0.8 * (1 - cos(a)) + Vector3(0, sin(a) * 0.8, 0))
		line.push_back(top)
		Machined.strut(m, line, Vector2(0.4, 0.4), along)
