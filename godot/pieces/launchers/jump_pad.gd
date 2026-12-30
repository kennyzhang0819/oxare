@tool
class_name JumpPad
extends AnimatableBody3D
# A low iron platform with a ramp all round up to its flat top, and in the middle of that a black square with rings of
# light rising off it. It throws whatever ball comes over the square straight up.

const HEIGHT := 0.35
# How high over its top the launch zone reaches.
const REACH := 0.5
const _RUN := 1.0
const _SQUARE := 0.3
const _CORNER := 0.28
const _BAR := 0.05

## Width (x) and length (z), ramps and all.
@export var size := Vector2(4, 4):
	set(v):
		size = v.max(Vector2(3, 3))
		Made.again(self)
## How high it throws the ball above its top.
@export_range(0.5, 30, 0.5, "or_greater") var rise := 6.0

var _was: Vector3

@onready var _zone: Area3D = $Zone
@onready var _burst: GPUParticles3D = $Burst


func _ready() -> void:
	_build()
	_was = global_position
	set_physics_process(not Engine.is_editor_hint())


# In the zone the ball's speed off the pad becomes what carries it the pad's rise above its top from where it is, so
# setting it again on the way up adds nothing. Its speed across the pad is left as it is.
func _physics_process(delta: float) -> void:
	var moving := (global_position - _was) / delta
	_was = global_position
	for ball: Ball in _zone.get_overlapping_bodies():
		var at := global_transform.affine_inverse() * ball.global_position
		var up := at.y - HEIGHT - Ball.RADIUS
		if maxf(absf(at.x), absf(at.z)) <= _square() / 2 and up <= REACH and up >= -0.3:
			if ball.launch(global_basis.y, moving, rise - maxf(0, up)):
				_burst.restart()


func _square() -> float:
	return _SQUARE * minf(size.x, size.y)


# The corners' rounding, at the foot of the ramps.
func _corner() -> float:
	return maxf(minf(size.x, size.y) * _CORNER, _RUN + 0.12)


# The flat top's outline moved out by `u`, at height `y`.
func _ring(u: float, y: float) -> PackedVector3Array:
	var h := size / 2 - Vector2(_RUN - u, _RUN - u)
	var r := maxf(0, _corner() - _RUN + u)
	var out := PackedVector3Array()
	for v in Poly.round_rect(2 * h.x, 2 * h.y, r, Vector2.ZERO, 12):
		out.push_back(Vector3(v.x, y, v.y))
	return out


func _build() -> void:
	Made.clear(self)
	Made.clear(_zone)
	Made.mesh(self, Model.shared("jump %s" % size, _draw))
	Made.mesh(self, Model.shared("jump rings %s" % size, _draw_rings), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT, 0)), false)
	# The solid's points: its foot, and its top edge rounded from flat to the slope.
	var pts := PackedVector3Array()
	var r := _round()
	var slope := atan2(HEIGHT, _RUN)
	for k in 4:
		var a := slope * k / 3
		pts.append_array(_ring(_inset(r) + r * sin(a), HEIGHT - r + r * cos(a)))
	pts.append_array(_ring(_RUN * (1 + Wedge.SINK / HEIGHT), -Wedge.SINK))
	Made.shape(self, Made.hull(pts))
	var zone := Vector3(_square(), REACH + 0.8, _square())
	Made.shape(_zone, Made.box(zone), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT + zone.y / 2, 0)))


func _round() -> float:
	return minf(0.08, HEIGHT / 2) * 0.99


# How far in the top ring is pulled for its rounded edge to meet the slope.
func _inset(r: float) -> float:
	return r * (_RUN - Vector2(HEIGHT, _RUN).length()) / HEIGHT


func _draw(m: Model) -> void:
	var h := HEIGHT
	var s := _square()
	var r := _round()
	var foot := (_RUN * (h + Wedge.SINK) - r * (Vector2(h, _RUN).length() + _RUN)) / h
	m.add(Surf.rounded_solid(_ring(foot, r - Wedge.SINK), _ring(_inset(r), h - r), r), Paint.IRON)
	var up := func(layer: int) -> Transform3D: return Transform3D(Surf.FLAT, Vector3(0, h + layer * Paint.LAYER, 0))
	m.add(Surf.patch(Poly.round_rect(s, s, _rounding())), Paint.BLACK, up.call(1))
	m.add(_hoop(0), Paint.LIGHT, up.call(2))
	m.add(_hoop(s * 0.22), Paint.STEEL, up.call(2))
	# An arrow up each of its four ramps.
	var half := size / 2 - Vector2(_RUN, _RUN) / 2
	for k in 4:
		var b := Basis(Vector3.UP, k * PI / 2)
		var at := Transform3D(b * Basis(Vector3.RIGHT, atan2(h, _RUN)) * Surf.FLAT, b * Vector3(0, h / 2 + 2 * Paint.LAYER, half.x if k % 2 else half.y))
		m.add(Surf.arrow(0.62, 0.09, 0.5), Paint.ARROWS, at.translated_local(Vector3(0, 0.12, 0)))


func _rounding() -> float:
	return minf(0.35, 0.3 * _square())


# A square line round the launch square, `inset` in from its edge.
func _hoop(inset: float) -> Surf:
	var s := _square() - 2 * inset
	var r := maxf(0.02, _rounding() - inset)
	return Surf.flat([Poly.round_rect(s + _BAR, s + _BAR, r + _BAR / 2), Poly.round_rect(s - _BAR, s - _BAR, r - _BAR / 2)])


func _draw_rings(m: Model) -> void:
	for k in 3:
		var hoop := _hoop(0)
		hoop.uv.fill(Vector2(k, 0))
		m.add(hoop, Paint.RISING, Transform3D(Surf.FLAT, Vector3(0, 0.02, 0)))
