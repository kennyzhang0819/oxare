class_name FloorMesh
# What the ball rolls on: platforms' tops welded into one triangle mesh, a second mesh of their sides and undersides, and
# convex solids filling them. Laid flat side by side, each platform's edges are bumps to a rolling ball; welded they are
# not. add() each platform, then weld(). docs/platforms.md.

const EPS := 1e-3
# Where two platforms meet, the lip is only this deep; an open edge has the whole of it.
const SEAM_DROP := 0.015
# And this wide, or the ball would hop on it.
const _SEAM := 0.45
const _LIP := Platform.LIP
const _DROP := Platform.LIP_DROP
const _STEPS := 4
# The solids stay this far below the surface, under the lip's chord, so the rolling ball never touches them.
const _SOLID_GAP := 0.03
const _CELL := 2000

var top := Geo.Tris.new()
var under := Geo.Tris.new()
var solids: Array[PackedVector3Array] = []

var _place := Transform3D.IDENTITY
var _patches: Array[Patch] = []
var _ids := {}
var _uses := {}
var _top_keys := {}
var _under_keys := {}


# Corners are whole thousandths of a unit, so two pieces weld exactly where their snapped corners coincide.
class Patch:
	var loops: Array[Array] = []
	# The platform's edge; an empty one means every edge is rim.
	var outline: PackedVector2Array
	# Laid out flat here and only bent as its vertices are emitted, so welding and lips are worked out flat.
	var bend := Callable()

	func rim(a: Vector3i, b: Vector3i) -> bool:
		if outline.is_empty():
			return true
		var m := Vector2(a.x + b.x, a.z + b.z) / 2000.0
		for i in outline.size():
			if m.distance_to(Geometry2D.get_closest_point_to_segment(m, outline[i], outline[(i + 1) % outline.size()])) < 2 * EPS:
				return true
		return false


# `place` is where the platform stands on this floor.
func add(platform: Platform, place := Transform3D.IDENTITY) -> void:
	_place = place
	platform._lay(self)


# One patch of a platform's top, called from its _lay(): its loops in the platform's own space, the outer one first. An
# `outline` in x and z says which edges are the platform's own rather than between two of its patches; with none they all
# are. `bend` then moves every point of it.
func lay(loops: Array[PackedVector3Array], outline := PackedVector2Array(), bend := Callable()) -> void:
	var q := Patch.new()
	for loop in loops:
		var out: Array[Vector3i] = []
		for v in loop:
			var u := _snap(_place * v)
			if out.is_empty() or (u != out[-1] and u != out[0]):
				out.append(u)
		if out.size() < 3:
			continue
		# Solid on the right: outer loops clockwise. A lone loop may come either way round.
		if loops.size() == 1 and Poly.area(_xz(out)) > 0:
			out.reverse()
		q.loops.append(out)
	for v in outline:
		var u := _units(_snap(_place * Vector3(v.x, 0, v.y)))
		q.outline.push_back(Vector2(u.x, u.z))
	if bend.is_valid():
		var place := _place
		var back := place.affine_inverse()
		q.bend = func(v: Vector3) -> Vector3: return (place * (bend.call(back * v) as Vector3)).snappedf(EPS)
	_patches.append(q)


func weld() -> FloorMesh:
	_split_edges()
	_count_uses()
	_split_seams()
	_count_uses()
	for q in _patches:
		_emit(q)
	_patches.clear()
	return self


func shape_into(body: CollisionObject3D) -> void:
	if top.idx.is_empty():
		return
	Made.shape(body, Made.surface(top))
	Made.shape(body, Made.surface(under))
	for pts in solids:
		Made.shape(body, Made.hull(pts))


static func _snap(v: Vector3) -> Vector3i:
	return Vector3i((v * 1000).round())


static func _units(v: Vector3i) -> Vector3:
	return Vector3(v) / 1000.0


static func _xz(loop: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector3i in loop:
		out.push_back(Vector2(v.x / 1000.0, v.z / 1000.0))
	return out


# Puts a corner in every level edge where another patch's corner lies on it, so both sides share it.
func _split_edges() -> void:
	var cells := {}
	var seen := {}
	for q in _patches:
		for loop in q.loops:
			for v: Vector3i in loop:
				if not seen.has(v):
					seen[v] = true
					cells.get_or_add(Vector3i(floori(v.x / float(_CELL)), v.y, floori(v.z / float(_CELL))), []).append(v)
	for q in _patches:
		for l in q.loops.size():
			var loop: Array = q.loops[l]
			var out: Array[Vector3i] = []
			for e in loop.size():
				var a: Vector3i = loop[e]
				var b: Vector3i = loop[(e + 1) % loop.size()]
				out.append(a)
				if a.y == b.y:
					for v in _on_edge(cells, a, b):
						if not v in out:
							out.append(v)
			q.loops[l] = out


# The known corners strictly inside the edge from a to b, in order along it.
func _on_edge(cells: Dictionary, a: Vector3i, b: Vector3i) -> Array[Vector3i]:
	var d := b - a
	var l2 := float(d.x * d.x + d.z * d.z)
	var hits: Array[Vector3i] = []
	if l2 < 1000:
		return hits
	var steep := absi(d.z) > absi(d.x)
	var a0 := a.z if steep else a.x
	var a1 := b.z if steep else b.x
	var o0 := a.x if steep else a.z
	var slope := (float(d.x) / d.z) if steep else (float(d.z) / d.x)
	for k in range(floori((mini(a0, a1) - 1) / float(_CELL)), floori((maxi(a0, a1) + 1) / float(_CELL)) + 1):
		# The edge's other coordinate where it crosses this row of cells.
		var u0 := o0 + (clampi(k * _CELL, mini(a0, a1), maxi(a0, a1)) - a0) * slope
		var u1 := o0 + (clampi((k + 1) * _CELL, mini(a0, a1), maxi(a0, a1)) - a0) * slope
		for m in range(floori((minf(u0, u1) - 2) / _CELL), floori((maxf(u0, u1) + 2) / _CELL) + 1):
			for v: Vector3i in cells.get(Vector3i(m, a.y, k) if steep else Vector3i(k, a.y, m), []):
				var t := ((v.x - a.x) * d.x + (v.z - a.z) * d.z) / l2
				if t > EPS and t < 1 - EPS and Vector2(a.x + d.x * t - v.x, a.z + d.z * t - v.z).length() < 1 and not v in hits:
					hits.append(v)
	hits.sort_custom(func(p: Vector3i, r: Vector3i) -> bool: return (p.x - a.x) * d.x + (p.z - a.z) * d.z < (r.x - a.x) * d.x + (r.z - a.z) * d.z)
	return hits


func _id(v: Vector3i) -> int:
	return _ids.get_or_add(v, _ids.size())


func _edge(a: Vector3i, b: Vector3i) -> int:
	var i := _id(a)
	var j := _id(b)
	return (i << 32) | j if i < j else (j << 32) | i


func _count_uses() -> void:
	_uses.clear()
	for q in _patches:
		for loop in q.loops:
			for i in loop.size():
				var k := _edge(loop[i], loop[(i + 1) % loop.size()])
				_uses[k] = _uses.get(k, 0) + 1


func _shared(a: Vector3i, b: Vector3i) -> bool:
	return _uses.get(_edge(a, b), 0) > 1


# Where a seam runs into an open edge, a corner one lip's width in, so the lip deepens only there. The piece across the
# seam adds the same point; if they differ the weld breaks.
func _split_seams() -> void:
	for q in _patches:
		for l in q.loops.size():
			var loop: Array = q.loops[l]
			var n := loop.size()
			var kind := PackedByteArray()
			for i in n:
				var a: Vector3i = loop[i]
				var b: Vector3i = loop[(i + 1) % n]
				kind.push_back(0 if not q.rim(a, b) else 1 if _shared(a, b) else 2)
			var out: Array[Vector3i] = []
			for i in n:
				var a: Vector3i = loop[i]
				var b: Vector3i = loop[(i + 1) % n]
				out.append(a)
				if kind[i] != 1:
					continue
				var length := Vector2(b.x - a.x, b.z - a.z).length() / 1000.0
				if length <= 2 * _LIP + EPS:
					continue
				if kind[(i + n - 1) % n] == 2:
					out.append(_between(a, b, _LIP / length))
				if kind[(i + 1) % n] == 2:
					out.append(_between(a, b, 1 - _LIP / length))
			q.loops[l] = out


# Measured from the lower corner, so the two patches sharing an edge round to the same point.
static func _between(a: Vector3i, b: Vector3i, t: float) -> Vector3i:
	if b < a:
		return _between(b, a, 1 - t)
	return Vector3i(roundi(a.x + (b.x - a.x) * t), roundi(a.y + (b.y - a.y) * t), roundi(a.z + (b.z - a.z) * t))


static func _vertex(mesh: Geo.Tris, keys: Dictionary, v: Vector3) -> int:
	var k := Vector3i(roundi(v.x * 1e5), roundi(v.y * 1e5), roundi(v.z * 1e5))
	var i: int = keys.get(k, -1)
	if i < 0:
		i = mesh.pos.size()
		keys[k] = i
		mesh.pos.push_back(v)
	return i


# How far the lip has dropped `s` in from its inner edge at depth `depth`: a quarter-round at an open edge, a cosine at
# a seam.
static func _drop(s: float, depth: float, w: float) -> float:
	if depth == _DROP:
		var u := (w - s) / w
		return _DROP - _DROP * sqrt(maxf(0, 1 - u * u))
	return (depth * (1 + cos((PI * s) / w))) / 2


func _emit(q: Patch) -> void:
	var bent := q.bend.is_valid()
	var top_v := func(v: Vector3) -> int: return _vertex(top, _top_keys, q.bend.call(v) if bent else v)
	var under_v := func(v: Vector3) -> int: return _vertex(under, _under_keys, q.bend.call(v) if bent else v)
	var flat: Array[PackedVector2Array] = []
	for loop in q.loops:
		flat.append(_xz(loop))
	var narrow := q.outline.is_empty()
	var gaps := Poly.edge_gaps(flat) if narrow else ([] as Array[PackedFloat64Array])
	var insets: Array[PackedVector3Array] = []
	for k in q.loops.size():
		insets.append(_emit_rim(q, k, gaps[k] if narrow else PackedFloat64Array(), top_v, under_v))
	_fill(top, insets, top_v, Vector3.ZERO, true)
	var bases: Array[PackedVector3Array] = []
	for loop in q.loops:
		var base := PackedVector3Array()
		for v: Vector3i in loop:
			base.push_back(_units(v))
		bases.append(base)
	_fill(under, bases, under_v, Vector3(0, -Platform.THICKNESS, 0), false)
	_emit_solids(q, bases, insets, flat)


# One loop's lip and side walls; returns its inset ring, where the flat top starts.
func _emit_rim(q: Patch, k: int, gaps: PackedFloat64Array, top_v: Callable, under_v: Callable) -> PackedVector3Array:
	var loop: Array = q.loops[k]
	var n := loop.size()
	var rim := PackedByteArray()
	var seam := PackedByteArray()
	var off := PackedFloat64Array()
	var dir := PackedVector2Array()
	for i in n:
		var a: Vector3i = loop[i]
		var b: Vector3i = loop[(i + 1) % n]
		var on := q.rim(a, b)
		rim.push_back(on)
		seam.push_back(on and _shared(a, b))
		var gap := gaps[i] if not gaps.is_empty() else INF
		var lip := _SEAM if seam[i] else _LIP
		off.push_back(lip * clampf((gap - 0.02) / (2 * lip), 0.05, 1) if on else 0.0)
		dir.push_back(Vector2(b.x - a.x, b.z - a.z).normalized())
	var inner := PackedVector3Array()
	for i in n:
		var h := (i + n - 1) % n
		var w := _units(loop[i])
		if not rim[h] and not rim[i]:
			inner.push_back(w)
			continue
		var da := dir[h]
		var db := dir[i]
		var na := Vector2(da.y, -da.x) * off[h]
		var nb := Vector2(db.y, -db.x) * off[i]
		var det := da.cross(db)
		var m: Vector2
		if rim[h] != rim[i]:
			# Where the lip meets an edge inside the platform, step along that edge: the strip on its other side does
			# the same, so the two weld. A corner a millimetre off leaves an edge the ball hops on.
			m = db * off[h] if rim[h] else -da * off[i]
		else:
			# On a straight edge the narrower lip wins, or it would cut across a hole close by.
			m = (na if off[h] < off[i] else nb) if absf(det) < 1e-6 else na + da * ((nb - na).cross(db) / det)
		# The inset point keeps the slope of the edges it moved along.
		var y: float = w.y
		for o: Vector3i in [loop[h], loop[(i + 1) % n]]:
			var e := _units(o) - w
			var l2 := e.x * e.x + e.z * e.z
			if l2 > 1e-12:
				y += ((m.x * e.x + m.y * e.z) / l2) * e.y
		inner.push_back(Vector3(snappedf(w.x + m.x, EPS), y, snappedf(w.z + m.y, EPS)))
	for i in n:
		var j := (i + 1) % n
		var o0 := _units(loop[i])
		var o1 := _units(loop[j])
		if rim[i]:
			# At a corner shared with an open edge both strips use the full depth, or the mesh stops welding.
			var d0 := _DROP if not seam[i] or _open_corner(rim, seam, i) else SEAM_DROP
			var d1 := _DROP if not seam[i] or _open_corner(rim, seam, j) else SEAM_DROP
			var a: int = top_v.call(o0 - Vector3(0, d0, 0))
			var b: int = top_v.call(o1 - Vector3(0, d1, 0))
			for s in range(1, _STEPS + 1):
				var t := float(s) / _STEPS
				var a2: int = top_v.call(inner[i] if s == _STEPS else o0.lerp(inner[i], t) - Vector3(0, _drop(off[i] * t, d0, off[i]), 0))
				var b2: int = top_v.call(inner[j] if s == _STEPS else o1.lerp(inner[j], t) - Vector3(0, _drop(off[i] * t, d1, off[i]), 0))
				top.add_tri(a, b2, b)
				top.add_tri(a, a2, b2)
				a = a2
				b = b2
		if _uses.get(_edge(loop[i], loop[j]), 0) == 1:
			var up := Vector3(0, -_DROP - 0.02, 0)
			var down := Vector3(0, -Platform.THICKNESS, 0)
			var at: int = under_v.call(o0 + up)
			var ab: int = under_v.call(o0 + down)
			var bb: int = under_v.call(o1 + down)
			under.add_tri(at, bb, ab)
			under.add_tri(at, under_v.call(o1 + up), bb)
	return inner


static func _open_corner(rim: PackedByteArray, seam: PackedByteArray, i: int) -> bool:
	var h := (i + rim.size() - 1) % rim.size()
	return (rim[h] and not seam[h]) or (rim[i] and not seam[i])


# Triangulates a face so that every corner on its edge is a triangle's corner too. A corner left out leaves an edge its
# neighbour doesn't share, and the ball hops on those however flat the floor.
func _fill(mesh: Geo.Tris, loops: Array[PackedVector3Array], vertex: Callable, shift: Vector3, up: bool) -> void:
	var flat: Array[PackedVector2Array] = []
	var all := PackedVector3Array()
	for loop in loops:
		var q := PackedVector2Array()
		for v in loop:
			q.push_back(Vector2(v.x, v.z))
			all.push_back(v)
		flat.append(q)
	var emit := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var i: int = vertex.call(a + shift)
		var j: int = vertex.call(b + shift)
		var k: int = vertex.call(c + shift)
		if ((b.z - a.z) * (c.x - a.x) - (b.x - a.x) * (c.z - a.z) < 0) == up:
			mesh.add_tri(i, j, k)
		else:
			mesh.add_tri(i, k, j)
	if loops.size() == 1 and loops[0].size() > 4 and _is_convex(flat[0]):
		_fan(loops[0], emit)
		return
	var t := _triangles(flat)
	if loops.size() == 1 and loops[0].size() == 4:
		for i in range(0, t.size(), 3):
			emit.call(all[t[i]], all[t[i + 1]], all[t[i + 2]])
		return
	for i in range(0, t.size(), 3):
		var ring := PackedVector3Array()
		for j in 3:
			var a := all[t[i + j]]
			var b := all[t[i + (j + 1) % 3]]
			ring.push_back(a)
			var on: Array[Vector3] = []
			for v in all:
				var d := Vector2(b.x - a.x, b.z - a.z)
				var e := Vector2(v.x - a.x, v.z - a.z)
				var s := e.dot(d) / d.length_squared()
				if s > 1e-5 and s < 1 - 1e-5 and (e - d * s).length() < 1.5e-3:
					on.append(v)
			on.sort_custom(func(p: Vector3, q: Vector3) -> bool: return Vector2(p.x - a.x, p.z - a.z).length_squared() < Vector2(q.x - a.x, q.z - a.z).length_squared())
			for v in on:
				ring.push_back(v)
		if ring.size() == 3:
			emit.call(ring[0], ring[1], ring[2])
		else:
			_fan(ring, emit)


# Triangles round the middle of a convex ring, one to each of its edges.
static func _fan(ring: PackedVector3Array, emit: Callable) -> void:
	var c := Vector3.ZERO
	for v in ring:
		c += v / ring.size()
	for i in ring.size():
		emit.call(c, ring[i], ring[(i + 1) % ring.size()])


static func _is_convex(q: PackedVector2Array) -> bool:
	var lo := 0.0
	var hi := 0.0
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		var x := (b - a).cross(q[(i + 2) % q.size()] - b)
		lo = minf(lo, x)
		hi = maxf(hi, x)
	return lo >= -1e-4 or hi <= 1e-4


static func _triangles(loops: Array[PackedVector2Array]) -> PackedInt32Array:
	if loops.size() == 1 and loops[0].size() == 4:
		return PackedInt32Array([0, 1, 2, 0, 2, 3])
	return Poly.triangulate(loops)


func _emit_solids(q: Patch, bases: Array[PackedVector3Array], insets: Array[PackedVector3Array], flat: Array[PackedVector2Array]) -> void:
	var low := Vector3(0, -Platform.THICKNESS, 0)
	var lip := Vector3(0, -_DROP - _SOLID_GAP, 0)
	if q.loops.size() == 1 and not q.bend.is_valid() and _is_convex(flat[0]):
		# One hull: the full outline from the underside to just under the lip, chamfered in to just under the surface.
		var cloud := PackedVector3Array()
		for v in bases[0]:
			cloud.push_back(v + low)
			cloud.push_back(v + lip)
		for v in insets[0]:
			cloud.push_back(v - Vector3(0, _SOLID_GAP, 0))
		solids.append(cloud)
		return
	# Cut by holes, or bent: a prism over each triangle up to just under the lip.
	var all := PackedVector3Array()
	for b in bases:
		all.append_array(b)
	var t := _triangles(flat)
	for i in range(0, t.size(), 3):
		var cloud := PackedVector3Array()
		for j in 3:
			for d: Vector3 in [low, lip]:
				var v := all[t[i + j]] + d
				cloud.push_back(q.bend.call(v) if q.bend.is_valid() else v)
		solids.append(cloud)
