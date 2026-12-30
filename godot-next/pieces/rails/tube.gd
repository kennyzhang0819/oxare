@tool
class_name Tube
extends PathPiece
# A glass tube the ball just fits, with a ring of rail round each mouth. Its curve is the line its floor runs along.

const RADIUS := 0.51
const SIDES := 20
const RING_T := 0.08
const RING_R := RADIUS + RING_T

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
	Made.mesh(self, Model.drawn(func(m: Model) -> void: m.add(Surf.smooth(skin), Paint.TUBE_GLASS)))
	Made.mesh(self, Model.drawn(func(m: Model) -> void:
		for q: Geo.Ring in [rings[0], rings[-1]]:
			m.frame = Transform3D(Basis.IDENTITY, q.c)
			draw_ring(m, q.d)))
	_line.clear()
	for q in rings:
		_line.push_back(q.c)
	_box = AABB(_line[0], Vector3.ZERO)
	for v in _line:
		_box = _box.expand(v)
	_box = _box.grow(RADIUS)


# A ring of rail with a light strip round its outside, its axis along `d`.
static func draw_ring(m: Model, d: Vector3) -> void:
	m.add(Surf.smooth(Geo.torus(RING_R, RING_T, 16, 48, d)), Paint.WHITE)
	m.add(Surf.smooth(Geo.torus(RING_R + RING_T * 0.85, 0.022, 6, 48, d)), Paint.GLOW_CYAN)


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
