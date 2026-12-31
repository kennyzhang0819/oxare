@tool
class_name Booster
extends Node3D
# A speed pad in the deck. Whatever touches it, the ball or something loose, is shot off along it (-z) there and then,
# whichever way it came, and straight down the middle. Its origin is on the surface.

# About how far it is from one bar to the next, and how much further each time.
const _APART := 0.6
const _GROW := 1.16
# How fast it brings something up to speed, in units a second each second: all but at once.
const _PUSH := 500.0
# How firmly it guides it to its middle.
const _GRIP := 60.0

## Width (x) and length (z).
@export var size := Vector2(2.4, 3):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)
## How fast it shoots, in units a second. By itself the ball rolls at about 7 at most, and it soon slows to that again.
@export_range(7, 30, 0.5, "or_greater") var speed := 17.0

var _was: Vector3
var _bars: MeshInstance3D
var _flash := 0.0

@onready var _zone: Area3D = $Zone


func _ready() -> void:
	_build()
	_was = global_position
	set_physics_process(not Engine.is_editor_hint())
	_zone.body_entered.connect(func(body: Node) -> void:
		_flash = 1
		if body is Ball:
			body.boosted.emit(-global_basis.z))


func _physics_process(delta: float) -> void:
	var moving := (global_position - _was) / delta
	_was = global_position
	for body: RigidBody3D in _zone.get_overlapping_bodies():
		_shoot(body, moving, delta)
	if _flash > 0:
		_flash = maxf(_flash - 3 * delta, 0)
		_bars.set_instance_shader_parameter(&"flash", _flash)


func _shoot(body: RigidBody3D, moving: Vector3, delta: float) -> void:
	var side := global_basis.x
	var at := global_basis.inverse() * (body.global_position - global_position)
	# To its middle in what is left of the pad, and no longer on its way there as it leaves.
	var left := at.z + size.y / 2
	var aside := clampf(-2 * at.x * speed / maxf(left, 0.3), -speed, speed) * clampf(2 * left, 0, 1)
	body.linear_velocity += side * (aside - (body.linear_velocity - moving).dot(side)) * minf(_GRIP * delta, 1)
	if body is Ball:
		body.hurry(-global_basis.z, global_basis.y, moving, speed, _PUSH * delta)
	else:
		body.linear_velocity -= global_basis.z * clampf(speed + (body.linear_velocity - moving).dot(global_basis.z), 0, _PUSH * delta)


func _build() -> void:
	Made.clear(self)
	Made.clear(_zone)
	Made.mesh(self, Model.shared("booster %s" % size, _draw))
	_bars = Made.mesh(self, Model.shared("booster bars %s" % size, _draw_bars), Transform3D.IDENTITY, false)
	Made.shape(_zone, Made.box(Vector3(size.x, 0.7, size.y)), Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0)))


func _draw(m: Model) -> void:
	m.add(Surf.patch(Poly.round_rect(size.x, size.y, 0.18)), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, Paint.LAYER, 0)))


# Thin bars bent to a point the way it shoots, further and further apart.
func _draw_bars(m: Model) -> void:
	var half := size.x / 2 - 0.28
	var bent := half * 0.55
	var wide := 0.11
	var outline := PackedVector2Array([Vector2(-half, -bent), Vector2(-half, wide - bent), Vector2(0, wide), Vector2(half, wide - bent), Vector2(half, -bent), Vector2.ZERO])
	var places := PackedFloat64Array([0.0])
	for k in maxi(1, roundi(size.y / _APART) - 1):
		places.push_back(places[-1] + pow(_GROW, k))
	for at in places:
		at /= places[-1]
		var bar := Machined.blade(outline, 0.03)
		bar.uv.fill(Vector2(at, 0))
		m.add(bar, Paint.BOOST, Transform3D(Surf.FLAT, Vector3(0, 0.014, lerpf(size.y / 2 - bent - 0.22, 0.2 + wide - size.y / 2, at))))
