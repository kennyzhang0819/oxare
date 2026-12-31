@tool
class_name Winch
extends Node3D
# A wheel of arms round a post that the ball pushes round, whichever way it likes. The dial round it lights up as it winds,
# and a Wire carries as much light on as it is wound: a Rig goes just that far. Its origin is on the surface.

signal power_changed(level: float)

const _HUB := 0.3
const _TALL := 0.95
const _ARM := Vector2(0.12, 0.16)

## From the post to the arms' ends.
@export_range(1.5, 6, 0.5, "or_greater") var reach := 2.5:
	set(v):
		reach = v
		Made.again(self)
@export_range(2, 6) var arms := 4:
	set(v):
		arms = maxi(v, 2)
		Made.again(self)
## How many times round it takes.
@export_range(0.25, 10, 0.25, "or_greater") var turns := 1.0
## Seconds it takes to run all the way back when nothing pushes it. With 0 it stays where it is left, and locks once it is
## wound all the way.
@export_range(0, 60, 0.5, "or_greater", "suffix:s") var runs_back := 0.0
## Seconds it holds before it runs back.
@export_range(0, 30, 0.5, "or_greater", "suffix:s") var holds := 3.0

var power := 0.0

# Seconds since anything pushed it.
var _alone := 0.0
# How far it is turned from where it began, below 0 clockwise.
var _wound := 0.0
var _dial: MeshInstance3D

@onready var wheel: RigidBody3D = $Wheel


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())
	if not Engine.is_editor_hint():
		wheel.top_level = true


func _physics_process(delta: float) -> void:
	var spin := wheel.angular_velocity.dot(global_basis.y)
	var whole := turns * TAU
	_alone = _alone + delta if wheel.get_colliding_bodies().is_empty() else 0.0
	if runs_back and _alone > holds:
		spin = move_toward(spin, -signf(_wound) * whole / runs_back, 8 * delta)
	var to := clampf(_wound + spin * delta, -whole, whole)
	# It stops dead at either end and where it began.
	if runs_back == 0 and absf(_wound) >= whole:
		to = _wound
	elif _wound and signf(to) != signf(_wound):
		to = 0
	wheel.angular_velocity = global_basis.y * ((to - _wound) / delta)
	_wound = to
	var level := snappedf(absf(_wound) / whole, 0.001)
	if level != power:
		power = level
		power_changed.emit(power)
		_dial.scale.x = -1.0 if _wound < 0 else 1.0
		_dial.set_instance_shader_parameter(&"reach", minf(power * turns, 1) * TAU * _dial_radius() + 0.15)


func _dial_radius() -> float:
	return reach + 0.3


func _build() -> void:
	Made.clear(self)
	Made.clear(wheel)
	wheel.top_level = false
	wheel.transform = Transform3D.IDENTITY
	Made.mesh(self, Model.shared("winch foot", func(m: Model) -> void:
		m.add(Surf.drum(_HUB + 0.12, 0, Machined.FOOT, 0.025), Paint.BLACK)))
	var post: StaticBody3D = $Post
	Made.clear(post)
	Made.shape(post, Made.cylinder(_HUB, _TALL), Transform3D(Basis.IDENTITY, Vector3(0, _TALL / 2, 0)))
	_dial = Made.mesh(self, Model.shared("winch dial %s" % reach, _draw_dial), Transform3D.IDENTITY, false)
	Made.mesh(wheel, Model.shared("winch %s %s" % [reach, arms], _draw))
	for k in arms:
		Made.shape(wheel, Made.box(Vector3(reach - _HUB, 0.62, _ARM.x), 0.03), _arm(k))


func _arm(k: int) -> Transform3D:
	var b := Basis(Vector3.UP, k * TAU / arms)
	return Transform3D(b, b * Vector3((reach + _HUB) / 2, 0, 0) + Vector3(0, 0.52, 0))


func _draw(m: Model) -> void:
	for k in arms:
		m.frame = _arm(k)
		var long := reach - _HUB
		for y: float in [-0.24, 0.24]:
			m.put(Surf.rounded_box(Vector3(long, 0.1, _ARM.x), 0.025, 1), Paint.WHITE, Vector3(0, y, 0))
		m.put(Surf.rounded_box(Vector3(0.1, 0.62, _ARM.x + 0.02), 0.025, 1), Paint.WHITE, Vector3(long / 2 - 0.05, 0, 0))
		m.put(Surf.box(Vector3(long - 0.1, 0.025, 0.025)), Paint.LIGHT, Vector3.ZERO)
	m.frame = Transform3D.IDENTITY
	Machined.wheel(m, _HUB + 0.16, _TALL + 0.02, _HUB * 0.8)
	m.add(Surf.drum(_HUB, 0.14, _TALL - 0.03, 0.03), Paint.BLACK)


# A ring in the deck that lights up from its near side round the way it is wound.
func _draw_dial(m: Model) -> void:
	var r := _dial_radius()
	var ring := Surf.ring(r + 0.04, r - 0.04, 128)
	for i in ring.pos.size():
		ring.uv[i] = Vector2(fposmod(atan2(ring.pos[i].x, -ring.pos[i].y), TAU) * r, 0)
	m.add(ring, Paint.POWER, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))
