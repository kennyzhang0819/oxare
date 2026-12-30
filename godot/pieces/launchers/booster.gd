@tool
class_name Booster
extends AnimatableBody3D
# Thin arches one behind the other, leaning the way they fling the ball: on through them, toward -z. Light runs from the
# first to the last. A ball that comes in at the far end is thrown back out of it.

const HEIGHT := 1.7
const LENGTH := 2.8
const _ARCHES := 7
const _BAR := 0.13
const _LEAN := deg_to_rad(18)

## Between the arches' legs.
@export_range(1.4, 8, 0.1, "or_greater") var width := 2.5:
	set(v):
		width = v
		Made.again(self)
## How fast the ball leaves it, in units a second. By itself it rolls at about 7 at most, and it soon slows to that again.
@export_range(7, 30, 0.5, "or_greater") var speed := 14.0

var _was: Vector3

@onready var _zone: Area3D = $Zone


func _ready() -> void:
	_build()
	_was = global_position
	set_physics_process(not Engine.is_editor_hint())


# From rest at the first arch it is up to speed by the last.
func _physics_process(delta: float) -> void:
	var moving := (global_position - _was) / delta
	_was = global_position
	for ball: Ball in _zone.get_overlapping_bodies():
		ball.hurry(-global_basis.z, global_basis.y, moving, speed, speed * speed / LENGTH * delta)


# Where an arch stands, and which way it leans.
func _place(k: int) -> Transform3D:
	var pitch := (LENGTH - 0.6) / (_ARCHES - 1)
	return Transform3D(Basis(Vector3.RIGHT, -_LEAN), Vector3(0, 0, LENGTH / 2 - 0.05 - k * pitch))


func _build() -> void:
	Made.clear(self)
	Made.clear(_zone)
	Made.mesh(self, Model.shared("booster %s" % width, _draw))
	for k in _ARCHES:
		var at := _place(k)
		for side: float in [-1.0, 1.0]:
			Made.shape(self, Made.box(Vector3(_BAR, HEIGHT, Machined.BAR), 0.02), at * Transform3D(Basis.IDENTITY, Vector3(side * (width + _BAR) / 2, HEIGHT / 2, 0)))
		Made.shape(self, Made.box(Vector3(width, _BAR, Machined.BAR), 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT - _BAR / 2, 0)))
	Made.shape(_zone, Made.box(Vector3(width, HEIGHT, LENGTH)), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT / 2, 0)))


func _draw(m: Model) -> void:
	var x := width / 2
	# Its feet reach under the deck, as it leans.
	var arch := PackedVector2Array([Vector2(-x - _BAR, -0.1), Vector2(-x - _BAR, HEIGHT), Vector2(x + _BAR, HEIGHT), Vector2(x + _BAR, -0.1), Vector2(x, -0.1), Vector2(x, HEIGHT - _BAR), Vector2(-x, HEIGHT - _BAR), Vector2(-x, -0.1)])
	for k in _ARCHES:
		m.frame = _place(k)
		# Every other one black, with light on its near edge.
		m.add(Machined.blade(arch, Machined.BAR), Paint.BLACK if k % 2 else Paint.WHITE)
		if k % 2 == 0:
			continue
		var line := Surf.new()
		for side: float in [-1.0, 1.0]:
			line.append(Surf.rect(0.024, HEIGHT), Transform3D(Basis.IDENTITY, Vector3(side * (x + _BAR / 2), HEIGHT / 2, 0)))
		line.append(Surf.rect(width + _BAR, 0.024), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT - _BAR / 2, 0)))
		line.uv.fill(Vector2(k / 2, 0))
		m.put(line, Paint.RUN_IN, Vector3(0, 0, Machined.BAR / 2 + 0.004))
	m.frame = Transform3D.IDENTITY
	m.add(Surf.patch(Poly.round_rect(width - 0.3, LENGTH, 0.12)), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))
	m.add(Surf.rect(0.035, LENGTH - 0.3), Paint.RUN, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF + Paint.LAYER, 0)))
