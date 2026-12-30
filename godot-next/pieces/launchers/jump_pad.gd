@tool
class_name JumpPad
extends AnimatableBody3D
# A low white platform with a ramp all round up to its flat top, and in the middle of that a launch square under three
# hovering amber ones. It throws whatever ball comes over the square straight up off it.

const HEIGHT := 0.35
# How high over its top the launch zone reaches.
const REACH := 0.5
const _RUN := 1.0
const _SQUARE := 0.3
const _CORNER := 0.28
const _BAR := 0.06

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
	Made.mesh(self, Model.shared("jump holo %s" % size, _draw_holo), Transform3D.IDENTITY, false)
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
	var half := size / 2 - Vector2(_RUN, _RUN)
	var s := _square()
	var rt := _corner() - _RUN
	var r := _round()
	var foot := (_RUN * (h + Wedge.SINK) - r * (Vector2(h, _RUN).length() + _RUN)) / h
	m.add(Surf.rounded_solid(_ring(foot, r - Wedge.SINK), _ring(_inset(r), h - r), r), Paint.BODY)
	var rs := Vent.rounding(s, s)
	var up := func(y: float) -> Transform3D: return Transform3D(Surf.FLAT, Vector3(0, h + y, 0))
	m.add(Surf.patch(Poly.round_rect(s, s, rs)), Paint.METAL, up.call(Paint.LAYER))
	var n := maxi(3, roundi((s - 0.12) / 0.15))
	var pitch := (s - 0.12) / n
	var inner := s / 2 - rs
	for i in n:
		for k in n:
			var c := Vector2(i + 0.5 - n / 2.0, k + 0.5 - n / 2.0) * pitch
			if (c.abs() - Vector2(inner, inner)).max(Vector2.ZERO).length() <= rs - 0.06 - pitch * 0.28:
				m.add(Surf.patch(Poly.circle(c, pitch * 0.28, 14)), Paint.TRIM, up.call(2 * Paint.LAYER))
	m.add(Surf.flat([Poly.round_rect(s + 0.05, s + 0.05, rs + 0.025), Poly.round_rect(s - 0.05, s - 0.05, rs - 0.025)]), Paint.LIGHT_LAUNCH, up.call(3 * Paint.LAYER))
	# The four ramp faces are alike: a vent over most of each one's straight part.
	var slope := atan2(h, _RUN)
	for k in 4:
		var b := Basis(Vector3.UP, k * PI / 2)
		m.frame = Transform3D(b * Basis(Vector3.RIGHT, slope), b * Vector3(0, h / 2, (half.x if k % 2 else half.y) + _RUN / 2))
		Vent.draw(m, maxf(0.3, 2 * ((half.y if k % 2 else half.x) - rt) * 0.9), Vector2(h, _RUN).length() * 0.72)
	m.frame = Transform3D.IDENTITY
	_draw_corners(m, half - Vector2(rt, rt), rt)


# Three hovering squares, the jump's sign. Their material makes each breathe a little behind the one below, told by UV.
func _draw_holo(m: Model) -> void:
	var s := _square()
	var rs := Vent.rounding(s, s)
	var outside := Poly.round_rect(s + _BAR, s + _BAR, rs + _BAR / 2)
	var inside := Poly.round_rect(s - _BAR, s - _BAR, rs - _BAR / 2)
	var hoop := Surf.flat([outside, inside])
	for k in 3:
		var y := HEIGHT + (k + 1) * REACH / 3
		for q: Array in [[hoop, Paint.HOLO, _BAR / 2], [hoop.turned(), Paint.HOLO, -_BAR / 2], [Surf.wall(outside, _BAR), Paint.HOLO, -_BAR / 2], [Surf.wall(inside, _BAR, true), Paint.HOLO, -_BAR / 2], [Surf.patch(inside), Paint.HOLO_FILL, 0.0]]:
			q[0].uv.fill(Vector2(k, 0))
			m.add(q[0], q[1], Transform3D(Surf.FLAT, Vector3(0, y + q[2], 0)))


# Each corner: a light panel holding a white triangle outlined in dark, pointing up the slope, and an orange arc near the
# foot. The fill is the outline's triangle shrunk about its incentre, so the border is even.
func _draw_corners(m: Model, at: Vector2, rt: float) -> void:
	var middle := -0.06
	var tb := 0.2
	var th := 0.31
	var yb := middle + 0.14
	var inc := (tb * th) / (tb + Vector2(tb, th).length())
	var tri := func(q: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for v: Vector2 in [Vector2(0, yb - th), Vector2(tb, yb), Vector2(-tb, yb)]:
			out.push_back(Vector2(v.x * q, yb - inc + (v.y - yb + inc) * q))
		return out
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		for q: Array in [
			[Poly.round_rect(0.6, 0.46, 0.1, Vector2(0, middle)), Paint.TRIM, Paint.OFF],
			[Poly.rounded(tri.call(1.0), 0.05), Paint.METAL, Paint.OFF + Paint.LAYER],
			[Poly.rounded(tri.call((inc - 0.045) / inc), 0.03), Paint.BODY, Paint.OFF + 2 * Paint.LAYER],
			[Poly.round_rect(0.64, 0.08, 0.04, Vector2(0, 0.29)), Paint.LIGHT_LAUNCH, Paint.OFF],
		]:
			m.add(_wrapped(q[0], c * at, c.angle(), rt, q[2]), q[1])


# Paint wrapped onto a rounded corner, a cone round `c` whose top radius is `rt`. The outline's x runs across the corner,
# as arc length at the middle of the slope and fanning out with the radius; its y runs down the slope from its middle.
# Each triangle is split small so the paint follows the curve.
static func _wrapped(outline: PackedVector2Array, c: Vector2, facing: float, rt: float, lift: float) -> Surf:
	var a := atan2(HEIGHT, _RUN)
	var l := Vector2(HEIGHT, _RUN).length()
	var src := Surf.patch(outline)
	var out := Surf.new()
	var put := func(v: Vector3) -> int:
		var th := facing + v.x / (rt + _RUN / 2)
		var d := l / 2 + v.y
		var rho := rt + d * cos(a)
		var n := Vector3(cos(th) * sin(a), cos(a), sin(th) * sin(a))
		return out.vert(Vector3(c.x + rho * cos(th), HEIGHT - d * sin(a), c.y + rho * sin(th)) + n * lift, n)
	for i in range(0, src.idx.size(), 3):
		# The slope's plane is seen from its other side, so each triangle turns over.
		var v0 := src.pos[src.idx[i]]
		var v1 := src.pos[src.idx[i + 1]] - v0
		var v2 := src.pos[src.idx[i + 2]] - v0
		var n := maxi(1, ceili(maxf(v1.length(), maxf(v2.length(), (v2 - v1).length())) / 0.12))
		for u in n:
			for w in n - u:
				var q0: int = put.call(v0 + (v1 * u + v2 * w) / n)
				var q1: int = put.call(v0 + (v1 * (u + 1) + v2 * w) / n)
				var q2: int = put.call(v0 + (v1 * u + v2 * (w + 1)) / n)
				out.tri(q0, q1, q2)
				if w < n - u - 1:
					out.tri(q1, put.call(v0 + (v1 * (u + 1) + v2 * (w + 1)) / n), q2)
	return out
