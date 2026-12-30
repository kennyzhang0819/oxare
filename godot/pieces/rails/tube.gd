@tool
class_name Tube
extends PathPiece
# A round cage the ball just fits: slim bars through steel hoops, with a line of light along its floor and a double hoop
# round each mouth. Its curve is the line its floor runs along.

const RADIUS := 0.51
const SIDES := 20
const RING_T := 0.08
const RING_R := RADIUS + RING_T
const _BARS := 6
const _BAR := 0.022
const _HOOPS := 1.3

var _line := PackedVector3Array()
var _box: AABB


func _make() -> void:
	var rings := PathRings.along(curve, corner_radius, Vector3(0, RADIUS, 0))
	if rings.size() < 2:
		return
	# One smooth skin, seen and solid from inside and out alike.
	var skin := Geo.sweep_tube(rings, RADIUS, true, SIDES)
	var solid := Made.surface(skin)
	solid.backface_collision = true
	Made.shape(body, solid)
	for q: Geo.Ring in [rings[0], rings[-1]]:
		Made.shape(body, Made.surface(Geo.torus(RING_R, RING_T, 16, 48, q.d)), Transform3D(Basis.IDENTITY, q.c))
	Made.mesh(self, Model.drawn(_draw.bind(rings)))
	_line.clear()
	for q in rings:
		_line.push_back(q.c)
	_box = AABB(_line[0], Vector3.ZERO)
	for v in _line:
		_box = _box.expand(v)
	_box = _box.grow(RADIUS)


func _draw(m: Model, rings: Array[Geo.Ring]) -> void:
	var lines := Geo.sweep_tube(rings, RADIUS + _BAR, false, _BARS).pos
	for j in _BARS:
		var bar: Array[Geo.Ring] = []
		for i in rings.size():
			bar.append(Geo.Ring.new(lines[i * _BARS + j], rings[i].d, rings[i].m))
		# The one its floor runs along is lit.
		m.add(Surf.smooth(Geo.sweep_tube(bar, _BAR, false, 6)), Paint.LIGHT if 2 * j == _BARS else Paint.IRON)
	for q in spots(rings, _HOOPS).slice(1, -1):
		m.add(Surf.smooth(Geo.torus(RADIUS + 2 * _BAR, 0.034, 8, 32, q.d)), Paint.WHITE, Transform3D(Basis.IDENTITY, q.c))
	for q: Geo.Ring in [rings[0], rings[-1]]:
		m.frame = Transform3D(Basis.IDENTITY, q.c)
		draw_ring(m, q.d)


# Two steel hoops side by side with light between them, their axis along `d`.
static func draw_ring(m: Model, d: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		m.put(Surf.smooth(Geo.torus(RING_R, 0.05, 12, 48, d)), Paint.WHITE, d * s * 0.075)
	m.add(Surf.smooth(Geo.torus(RING_R, 0.03, 6, 48, d)), Paint.LIGHT)


# The way along the tube at a point in the world, or zero when that is outside its two mouths.
func heading_at(at: Vector3) -> Vector3:
	var v := to_local(at)
	if not _box.has_point(v):
		return Vector3.ZERO
	var best := RADIUS
	var out := Vector3.ZERO
	var last := _line.size() - 2
	for i in last + 1:
		var d := _line[i + 1] - _line[i]
		var u := (v - _line[i]).dot(d) / d.length_squared()
		if (i == 0 and u < 0) or (i == last and u > 1):
			continue
		var off := v.distance_to(_line[i] + d * clampf(u, 0, 1))
		if off < best:
			best = off
			out = d
	return (global_basis * out).normalized()


# The level way from its first mouth to its last.
func chord() -> Vector2:
	var d := global_basis * (_line[-1] - _line[0])
	return Vector2(d.x, d.z).normalized()
