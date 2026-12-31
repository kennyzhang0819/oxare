class_name PlatformMesh
# A platform as it is drawn: two thin steel plates, framing the deck above and below, and between them a black core set
# back from their edges with light in it. Built as a flat strip, x along its length and z across, then bent. Set what it
# needs, then build(). docs/platforms.md.

# What each group of triangles is; a mesh has one surface per kind it uses.
enum { FACE, WALL, LIP, BORDER }
const PAINTS := {FACE: Paint.DECK, WALL: Paint.EDGE, LIP: Paint.RIM, BORDER: Paint.RIM}

const _CORNER_STEPS := 5
const _LIP_STEPS := 4
# How rounded its corners are, seen from above.
const _ROUND := 0.5
# How thick each plate is, and how far back the core between them is.
const _PLATE := 0.21
const _CORE_IN := 0.4

# Lays it along a curve's centre line.
var strip: CurveStrip
# Height at 0..1 along it.
var rise := Callable()
# Roll in radians at each z.
var twist := Callable()
# Any other bend, point by point.
var deform := Callable()
var cuts: Array[PackedVector2Array] = []
# Replaces the rectangle; clockwise from above.
var outline := PackedVector2Array()
# Leaves its middle open from this far in; 0 leaves nothing out.
var open := 0.0

var pos := PackedVector3Array()
var uv := PackedVector2Array()
# Triangles per kind.
var tris: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]

var _length: float
var _width: float
var _kind := FACE
var _wall := PackedByteArray()
var _around := PackedFloat32Array()
var _out := PackedVector2Array()
var _step := 2.0
var _half := 0.0
var _b := 0.0
var _g := 0.0
var _r := 0.0
# How far in from the edge each point under a plate is, as a share of the way to the core.
var _under := PackedFloat32Array()


# One loop of the outline, solid on its right, with what each of its corners needs to be rounded at any inset.
class Loop:
	var pts: PackedVector2Array
	# Each edge's lip scaled down where the next edge facing it is close, and each corner's rounding where it is short.
	var scale: PackedFloat64Array
	var fit := PackedFloat64Array()
	var n1 := PackedVector2Array()
	var n2 := PackedVector2Array()
	var t1 := PackedFloat64Array()
	var dt := PackedFloat64Array()
	var det := PackedFloat64Array()

	func _init(loop: PackedVector2Array, lip_scale: PackedFloat64Array) -> void:
		pts = loop
		scale = lip_scale
		var n := pts.size()
		for i in n:
			var before := _inward(posmod(i - 1, n))
			var after := _inward(i)
			n1.push_back(before)
			n2.push_back(after)
			det.push_back(before.cross(after))
			t1.push_back(before.angle())
			dt.push_back(wrapf(after.angle() - before.angle(), -PI, PI))
			fit.push_back(1.0)

	func _inward(i: int) -> Vector2:
		var d := (pts[(i + 1) % pts.size()] - pts[i]).normalized()
		return Vector2(d.y, -d.x)


func _init(length: float, width: float) -> void:
	_length = length
	_width = width


func build() -> PlatformMesh:
	var thick := Platform.THICKNESS
	var fine := twist.is_valid() or deform.is_valid()
	_half = _length / 2
	_step = 0.5 if fine else 1.0 if strip or rise.is_valid() else 2.0
	_b = maxf(0.01, minf(Platform.LIP, minf(_width, _length) / 2 - 0.01))
	_g = maxf(0, minf(Platform.FRAME - Platform.LIP, minf(_width, _length) / 2 - _b - 0.01))
	_r = minf(_ROUND, _b + _g + 0.08)
	var core := minf(_CORE_IN, (_b + _g) * 0.95)
	var by := maxf(0.01, minf(Platform.LIP_DROP, thick / 2 - 0.01))
	var cut := not cuts.is_empty() or not outline.is_empty()
	if outline.is_empty():
		outline = PackedVector2Array([Vector2(-_half, -_width / 2), Vector2(-_half, _width / 2), Vector2(_half, _width / 2), Vector2(_half, -_width / 2)])
	var parts: Array[Array] = []
	for region: Array in (Poly.cut_region(outline, cuts) if cut else [[outline]]):
		var gaps := Poly.edge_gaps(region) if cut else ([] as Array[PackedFloat64Array])
		var loops: Array[Loop] = []
		for k in region.size():
			var scale := PackedFloat64Array()
			for i in region[k].size():
				scale.push_back(clampf((gaps[k][i] - 0.02) / (2 * (_b + _g)), 0.05, 1) if cut else 1.0)
			var loop := Loop.new(region[k], scale)
			_fit_corners(loop)
			loops.append(loop)
		parts.append(loops)

	for side: float in [1.0, -1.0]:
		var y := 0.0 if side > 0 else -thick
		_kind = LIP
		for loops in parts:
			for loop: Loop in loops:
				var prev := -1
				for k in _LIP_STEPS + 1:
					var t := (float(k) / _LIP_STEPS) * (PI / 2)
					var ring := _add_ring(loop, _b * (1 - cos(t)), y - side * by * (1 - sin(t)))
					if prev >= 0:
						_join(prev, ring, side)
					prev = ring
				_join(_add_ring(loop, 0, y - side * by), _add_ring(loop, 0, y - side * _PLATE), 0)
		_kind = BORDER
		if _g > 0:
			for loops in parts:
				for loop: Loop in loops:
					_join(_add_ring(loop, _b, y), _add_ring(loop, _b + _g, y), side)
		_kind = FACE
		for loops in parts:
			if cut and open == 0:
				_carved_face(loops, y, side)
			else:
				_grid_face(loops[0], y, side, fine)
	_kind = WALL
	for loops in parts:
		for loop: Loop in loops:
			for side: float in [1.0, -1.0]:
				var y := -_PLATE if side > 0 else _PLATE - thick
				var first := pos.size()
				var rim := _add_ring(loop, 0, y, true)
				var inner := _add_ring(loop, core, y, true)
				_join(rim, inner, -side)
				_under.resize(pos.size())
				for i in range(first, pos.size()):
					_under[i] = 0.01 if i < inner else 1.0
			_join(_add_ring(loop, core, -_PLATE, true), _add_ring(loop, core, _PLATE - thick, true), 0)
	_under.resize(pos.size())

	# In units, and from the flat strip, so the tiles keep their size on a twist or a curl. The core's runs round it and up
	# from 0 to 1, and under the plates on from 1 at their edge to 2 at the core.
	uv.resize(pos.size())
	for i in pos.size():
		var v := pos[i]
		uv[i] = Vector2(_around[i], 1 + _under[i] if _under[i] > 0 else v.y / thick + 1) if _wall[i] else Vector2(v.x, v.z)
	for i in pos.size():
		var v := pos[i]
		if twist.is_valid():
			v = Basis(Vector3.BACK, twist.call(v.z)) * v
		if deform.is_valid():
			v = deform.call(v)
		if rise.is_valid():
			v.y += rise.call((v.x + _half) / _length)
		if strip:
			var q := strip.at(v.x + _half, strip.middle + v.z)
			v = Vector3(q.x, v.y, q.y)
			if not _wall[i]:
				uv[i] = q
		pos[i] = v
	return self


# A corner `o` in from the outline: its arc's centre and radius, on the inside or outside as the corner turns.
func _corner(loop: Loop, i: int, o: float) -> Vector3:
	var s1 := loop.scale[(i + loop.pts.size() - 1) % loop.pts.size()]
	var s2 := loop.scale[i]
	var r := _r * minf(s1, s2)
	var om := o * minf(s1, s2)
	return _arc(loop, i, s1, s2, o, (-maxf(r - om, 0) if loop.det[i] < 0 else r + om) * loop.fit[i])


func _arc(loop: Loop, i: int, s1: float, s2: float, o: float, rho: float) -> Vector3:
	var v := loop.pts[i]
	var a := loop.n1[i]
	var c := loop.n2[i]
	var det := loop.det[i]
	if absf(det) < 1e-6:
		return Vector3(v.x + a.x * (o * s1 - rho), v.y + a.y * (o * s1 - rho), rho)
	var c1 := a.dot(v) + o * s1 - rho
	var c2 := c.dot(v) + o * s2 - rho
	return Vector3((c1 * c.y - c2 * a.y) / det, (a.x * c2 - c.x * c1) / det, rho)


# Shrinks the rounding of corners too close together for both arcs to fit on the edge between them.
func _fit_corners(loop: Loop) -> void:
	var insets := PackedFloat64Array([0.0])
	for k in _LIP_STEPS:
		insets.push_back(_b * (1 - cos(((k + 1.0) / _LIP_STEPS) * (PI / 2))))
	insets.push_back(_b + _g)
	var n := loop.pts.size()
	for it in 12:
		var bad := {}
		for o in insets:
			var cs := PackedVector3Array()
			for i in n:
				cs.push_back(_corner(loop, i, o))
			for i in n:
				var j := (i + 1) % n
				var d := loop.pts[j] - loop.pts[i]
				var u := loop.n2[i]
				var a := Vector2(cs[i].x, cs[i].y) + u * cs[i].z
				var c := Vector2(cs[j].x, cs[j].y) + u * cs[j].z
				if (a - loop.pts[i]).dot(d) > (c - loop.pts[i]).dot(d) + 1e-5:
					bad[i] = true
					bad[j] = true
		if bad.is_empty():
			return
		for i: int in bad:
			loop.fit[i] *= 0.7


# Adds the loop drawn `o` in from the outline at height `y`; `square` leaves its corners sharp. Returns its first vertex.
# Every ring of a loop has the same points along it, or the strips between rings would not line up.
func _add_ring(loop: Loop, o: float, y: float, wall := false, square := false) -> int:
	var first := pos.size()
	var n := loop.pts.size()
	var corners := PackedVector3Array()
	for i in n:
		corners.push_back(_arc(loop, i, loop.scale[(i + n - 1) % n], loop.scale[i], o, 0) if square else _corner(loop, i, o))
	var around := 0.0
	var last := Vector2.INF
	for i in n:
		var c := corners[i]
		var p := Vector2.ZERO
		for k in _CORNER_STEPS + 1:
			var u := Vector2.from_angle(loop.t1[i] + (loop.dt[i] * k) / _CORNER_STEPS)
			p = Vector2(c.x, c.y) + u * c.z
			if last != Vector2.INF:
				around += p.distance_to(last)
			last = p
			_push(p, y, wall, around, -u)
		var next := corners[(i + 1) % n]
		var to := Vector2(next.x, next.y) + Vector2.from_angle(loop.t1[(i + 1) % n]) * next.z
		var from := p
		for t in _stops(loop.pts[i], loop.pts[(i + 1) % n], from, to):
			p = from.lerp(to, t)
			around += p.distance_to(last)
			last = p
			_push(p, y, wall, around, -loop.n2[i])
	return first


# Where along the edge from corner to corner a ring breaks: evenly, and on a curve exactly where its arc begins and ends.
func _stops(a: Vector2, b: Vector2, from: Vector2, to: Vector2) -> PackedFloat64Array:
	var segs := maxi(1, ceili(a.distance_to(b) / _step))
	var out := PackedFloat64Array()
	for k in range(1, segs):
		out.push_back(float(k) / segs)
	if strip and strip.straight > 0 and absf(b.y - a.y) < 1e-6:
		for u: float in [strip.straight - _half, strip.length - strip.straight - _half]:
			if (u - a.x) * (u - b.x) < 0:
				out.push_back(clampf((u - from.x) / (to.x - from.x), 0, 1))
		out.sort()
	return out


func _push(p: Vector2, y: float, wall: bool, around: float, outward: Vector2) -> void:
	pos.push_back(Vector3(p.x, y, p.y))
	_wall.push_back(wall)
	_around.push_back(around)
	_out.push_back(outward)


# One triangle, wound so it faces the way `hint` points. One as thin as a hair is left out: it is never seen, but the
# renderer can divide by nothing on it, and that pixel flares up.
func _tri(a: int, b: int, c: int, hint: Vector3) -> void:
	var twice := (pos[b] - pos[a]).cross(pos[c] - pos[a])
	if twice.length() < 1e-3 * maxf(pos[a].distance_to(pos[b]), maxf(pos[b].distance_to(pos[c]), pos[c].distance_to(pos[a]))):
		return
	var away := twice.dot(hint) > 0
	tris[_kind].append_array([a, c, b] if away else [a, b, c])


# Joins two rings of the same loop, the first of them the outer.
func _join(ra: int, rb: int, up: float) -> void:
	var n := absi(rb - ra)
	for i in n:
		var j := (i + 1) % n
		var o := _out[ra + i]
		var hint := Vector3(o.x, up, o.y)
		_tri(ra + i, ra + j, rb + j, hint)
		_tri(ra + i, rb + j, rb + i, hint)


# A plain platform's tiled face: a strip in to square corners, then a grid.
func _grid_face(loop: Loop, y: float, up: float, fine: bool) -> void:
	var o := _b + _g
	var rf := _r - o
	if open > 0:
		_join(_add_ring(loop, o, y), _add_ring(loop, maxf(open, o), y, false, true), up)
		return
	if rf > 0:
		_join(_add_ring(loop, o, y), _add_ring(loop, o + rf, y, false, true), up)
	var ga := _length / 2 - o - rf
	var gb := _width / 2 - o - rf
	var nx := maxi(1, ceili(_length / _step))
	var nz := maxi(1, ceili(_width / (_step if fine else 2.0)))
	var first := pos.size()
	for j in nz + 1:
		for i in nx + 1:
			_push(Vector2(-ga + (2 * ga * i) / nx, -gb + (2 * gb * j) / nz), y, false, 0, Vector2.ZERO)
	var hint := Vector3(0, up, 0)
	for j in nz:
		for i in nx:
			var a := first + j * (nx + 1) + i
			_tri(a, a + 1, a + nx + 2, hint)
			_tri(a, a + nx + 2, a + nx + 1, hint)


# A shaped or holed platform's tiled face: everything inside its border, triangulated.
func _carved_face(loops: Array, y: float, up: float) -> void:
	var first := pos.size()
	var contours: Array[PackedVector2Array] = []
	for loop: Loop in loops:
		var from := _add_ring(loop, _b + _g, y)
		var q := PackedVector2Array()
		for i in range(from, pos.size()):
			q.push_back(Vector2(pos[i].x, pos[i].z))
		contours.append(q)
	var t := Poly.triangulate(contours)
	for i in range(0, t.size(), 3):
		_tri(first + t[i], first + t[i + 1], first + t[i + 2], Vector3(0, up, 0))


# One surface to each kind of triangle in `paints`, painted as it says.
func mesh(paints := PAINTS) -> ArrayMesh:
	var all := PackedInt32Array()
	for t in tris:
		all.append_array(t)
	var normals := Geo.vertex_normals(pos, all)
	var out := ArrayMesh.new()
	for kind: int in paints:
		if tris[kind].is_empty():
			continue
		var at := {}
		var idx := PackedInt32Array()
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		for i in tris[kind]:
			var k: int = at.get(i, -1)
			if k < 0:
				k = p.size()
				at[i] = k
				p.push_back(pos[i])
				n.push_back(normals[i])
				u.push_back(uv[i])
			idx.push_back(k)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = p
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TEX_UV] = u
		arrays[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, paints[kind])
	return out


# The whole of it as one solid, for a plain one that leans or moves.
func hull() -> ConvexPolygonShape3D:
	var pts := PackedVector3Array()
	var seen := {}
	for i in tris[LIP]:
		if not seen.has(i):
			seen[i] = true
			pts.push_back(pos[i])
	return Made.hull(pts)
