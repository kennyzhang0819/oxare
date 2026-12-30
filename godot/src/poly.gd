class_name Poly
extends RefCounted
# Shapes on the x-z plane as Vector2 lists (y holding z): cutting holes out of a slab, and triangulating what is left.


static func area(q: PackedVector2Array) -> float:
	var a := 0.0
	for i in q.size():
		a += q[i].cross(q[(i + 1) % q.size()])
	return a / 2


# Drops repeated points and those in the middle of a straight edge.
static func _tidy(q: PackedVector2Array) -> PackedVector2Array:
	var pts := q.duplicate()
	var i := 0
	var kept := 0
	while pts.size() >= 3 and kept < pts.size():
		var n := pts.size()
		i = i % n
		var a := pts[(i + n - 1) % n]
		var b := pts[i]
		var c := pts[(i + 1) % n]
		if a.distance_to(b) < 1e-5 or absf((b - a).cross(c - b)) < 1e-6:
			pts.remove_at(i)
			kept = 0
			i = posmod(i - 1, pts.size())
		else:
			kept += 1
			i += 1
	return pts


# The cuts joined where they meet, each a single outline; `islands` takes any piece left standing inside a ring of them.
static func _union(cuts: Array[PackedVector2Array], islands: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for c in cuts:
		var cur := c
		var i := 0
		while i < out.size():
			var solid: Array[PackedVector2Array] = []
			var holes: Array[PackedVector2Array] = []
			for r in Geometry2D.merge_polygons(cur, out[i]):
				if Geometry2D.is_polygon_clockwise(r):
					holes.append(r)
				else:
					solid.append(r)
			if solid.size() == 1:
				cur = solid[0]
				islands.append_array(holes)
				out.remove_at(i)
				i = 0
			else:
				i += 1
		out.append(cur)
	return out


# What is left of `outline` once `cuts` are taken out, as regions of loops, the outer one first. Outer loops come out
# clockwise and holes anticlockwise (solid on the right): platform.gd and floor.gd rely on it.
static func cut_region(outline: PackedVector2Array, cuts: Array[PackedVector2Array]) -> Array[Array]:
	var islands: Array[PackedVector2Array] = []
	var outers: Array[PackedVector2Array] = [outline]
	var holes: Array[PackedVector2Array] = []
	for cut in _union(cuts, islands):
		var next: Array[PackedVector2Array] = []
		for o in outers:
			for r in Geometry2D.clip_polygons(o, cut):
				if Geometry2D.is_polygon_clockwise(r):
					holes.append(r)
				else:
					next.append(r)
		outers = next
	for island in islands:
		for r in Geometry2D.intersect_polygons(island, outline):
			outers.append(r)
	var out: Array[Array] = []
	for o in outers:
		var loop := _tidy(o)
		if loop.size() < 3 or absf(area(loop)) < 1:
			continue
		if area(loop) > 0:
			loop.reverse()
		var region: Array[PackedVector2Array] = [loop]
		for h in holes:
			var hole := _tidy(h)
			if hole.size() < 3 or not Geometry2D.is_point_in_polygon(hole[0], loop):
				continue
			if area(hole) < 0:
				hole.reverse()
			region.append(hole)
		out.append(region)
	return out


# How much solid lies inward of each edge before the next edge facing it, per loop.
static func edge_gaps(loops: Array) -> Array[PackedFloat64Array]:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for q: PackedVector2Array in loops:
		for i in q.size():
			a.push_back(q[i])
			b.push_back(q[(i + 1) % q.size()])
	var n := PackedVector2Array()
	for i in a.size():
		var d := (b[i] - a[i]).normalized()
		n.push_back(Vector2(d.y, -d.x))
	var gap := PackedFloat64Array()
	for e in a.size():
		var w := INF
		for f in a.size():
			if a[f] == b[e] or b[f] == a[e] or n[e].dot(n[f]) > -0.5:
				continue
			if maxf((a[f] - a[e]).dot(n[e]), (b[f] - a[e]).dot(n[e])) <= 1e-5:
				continue
			w = minf(w, minf(minf(_dist(a[e], a[f], b[f]), _dist(b[e], a[f], b[f])), minf(_dist(a[f], a[e], b[e]), _dist(b[f], a[e], b[e]))))
		gap.push_back(w)
	var out: Array[PackedFloat64Array] = []
	var k := 0
	for q: PackedVector2Array in loops:
		out.append(gap.slice(k, k + q.size()))
		k += q.size()
	return out


static func _dist(v: Vector2, a: Vector2, b: Vector2) -> float:
	return v.distance_to(Geometry2D.get_closest_point_to_segment(v, a, b))


# Triangles of a region (its outer loop, then holes) as indices into the loops laid end to end.
static func triangulate(loops: Array) -> PackedInt32Array:
	if loops.size() == 1:
		var t := Geometry2D.triangulate_polygon(loops[0])
		if not t.is_empty():
			return t
	return Earcut.new(loops).out


# Ear clipping with holes, after Mapbox's earcut (ISC licence): each hole is bridged into the outer loop, then ears
# are cut off one at a time.
class Earcut:
	var out := PackedInt32Array()
	var _x := PackedFloat64Array()
	var _y := PackedFloat64Array()
	var _id := PackedInt32Array()
	var _next := PackedInt32Array()
	var _prev := PackedInt32Array()

	func _init(loops: Array) -> void:
		var outer := _ring(loops[0], 0, true)
		if outer < 0 or _next[outer] == _prev[outer]:
			return
		var first: int = loops[0].size()
		var lefts: Array[int] = []
		for k in range(1, loops.size()):
			var p := _ring(loops[k], first, false)
			first += loops[k].size()
			if p < 0:
				continue
			var left := p
			var q := _next[p]
			while q != p:
				if _x[q] < _x[left] or (_x[q] == _x[left] and _y[q] < _y[left]):
					left = q
				q = _next[q]
			lefts.append(left)
		lefts.sort_custom(func(a: int, b: int) -> bool: return _x[a] < _x[b])
		for h in lefts:
			var bridge := _find_bridge(h, outer)
			if bridge >= 0:
				var back := _split(bridge, h)
				_filter(back, _next[back])
				outer = _filter(bridge, _next[bridge])
		_clip(outer, 0)

	func _node(i: int, v: Vector2, last: int) -> int:
		var p := _x.size()
		_x.push_back(v.x)
		_y.push_back(v.y)
		_id.push_back(i)
		if last < 0:
			_next.push_back(p)
			_prev.push_back(p)
		else:
			_next.push_back(_next[last])
			_prev.push_back(last)
			_prev[_next[last]] = p
			_next[last] = p
		return p

	func _drop(p: int) -> void:
		_prev[_next[p]] = _prev[p]
		_next[_prev[p]] = _next[p]

	func _ring(q: PackedVector2Array, first: int, clockwise: bool) -> int:
		var last := -1
		var sum := 0.0
		for i in q.size():
			var a := q[posmod(i - 1, q.size())]
			sum += (a.x - q[i].x) * (q[i].y + a.y)
		if clockwise == (sum > 0):
			for i in q.size():
				last = _node(first + i, q[i], last)
		else:
			for i in range(q.size() - 1, -1, -1):
				last = _node(first + i, q[i], last)
		if last >= 0 and _same(last, _next[last]):
			_drop(last)
			last = _next[last]
		return last

	func _same(a: int, b: int) -> bool:
		return _x[a] == _x[b] and _y[a] == _y[b]

	func _area(p: int, q: int, r: int) -> float:
		return (_y[q] - _y[p]) * (_x[r] - _x[q]) - (_x[q] - _x[p]) * (_y[r] - _y[q])

	func _filter(start: int, end := -1) -> int:
		if start < 0:
			return start
		if end < 0:
			end = start
		var p := start
		while true:
			var again := false
			if _same(p, _next[p]) or _area(_prev[p], p, _next[p]) == 0:
				_drop(p)
				p = _prev[p]
				end = p
				if p == _next[p]:
					break
				again = true
			else:
				p = _next[p]
			if not again and p == end:
				break
		return end

	func _inside(ax: float, ay: float, bx: float, by: float, cx: float, cy: float, px: float, py: float) -> bool:
		return (cx - px) * (ay - py) >= (ax - px) * (cy - py) and (ax - px) * (by - py) >= (bx - px) * (ay - py) and (bx - px) * (cy - py) >= (cx - px) * (by - py)

	func _is_ear(b: int) -> bool:
		var a := _prev[b]
		var c := _next[b]
		if _area(a, b, c) >= 0:
			return false
		var x0 := minf(_x[a], minf(_x[b], _x[c]))
		var x1 := maxf(_x[a], maxf(_x[b], _x[c]))
		var y0 := minf(_y[a], minf(_y[b], _y[c]))
		var y1 := maxf(_y[a], maxf(_y[b], _y[c]))
		var p := _next[c]
		while p != a:
			var px := _x[p]
			var py := _y[p]
			if px >= x0 and px <= x1 and py >= y0 and py <= y1 and not _same(p, a) and _inside(_x[a], _y[a], _x[b], _y[b], _x[c], _y[c], px, py) and _area(_prev[p], p, _next[p]) >= 0:
				return false
			p = _next[p]
		return true

	func _clip(ear: int, stage: int) -> void:
		if ear < 0:
			return
		var stop := ear
		while _prev[ear] != _next[ear]:
			var before := _prev[ear]
			var after := _next[ear]
			if _is_ear(ear):
				out.push_back(_id[before])
				out.push_back(_id[ear])
				out.push_back(_id[after])
				_drop(ear)
				ear = _next[after]
				stop = ear
				continue
			ear = after
			if ear == stop:
				if stage == 0:
					_clip(_filter(ear), 1)
				elif stage == 1:
					_clip(_cure(_filter(ear)), 2)
				else:
					_split_clip(ear)
				break

	# Cuts off small self-crossings.
	func _cure(start: int) -> int:
		var p := start
		while true:
			var a := _prev[p]
			var b := _next[_next[p]]
			if not _same(a, b) and _crosses(a, p, _next[p], b) and _locally_inside(a, b) and _locally_inside(b, a):
				out.push_back(_id[a])
				out.push_back(_id[p])
				out.push_back(_id[b])
				var after := _next[p]
				_drop(p)
				_drop(after)
				p = b
				start = b
			p = _next[p]
			if p == start:
				break
		return _filter(p)

	func _split_clip(start: int) -> void:
		var a := start
		while true:
			var b := _next[_next[a]]
			while b != _prev[a]:
				if _id[a] != _id[b] and _valid_diagonal(a, b):
					var c := _split(a, b)
					a = _filter(a, _next[a])
					c = _filter(c, _next[c])
					_clip(a, 0)
					_clip(c, 0)
					return
				b = _next[b]
			a = _next[a]
			if a == start:
				return

	func _find_bridge(hole: int, outer: int) -> int:
		var hx := _x[hole]
		var hy := _y[hole]
		var qx := -INF
		var m := -1
		var p := outer
		while true:
			var n := _next[p]
			if hy <= _y[p] and hy >= _y[n] and _y[n] != _y[p]:
				var x := _x[p] + ((hy - _y[p]) * (_x[n] - _x[p])) / (_y[n] - _y[p])
				if x <= hx and x > qx:
					qx = x
					m = p if _x[p] < _x[n] else n
					if x == hx:
						return m
			p = n
			if p == outer:
				break
		if m < 0:
			return -1
		var stop := m
		var mx := _x[m]
		var my := _y[m]
		var best := INF
		p = m
		while true:
			if hx >= _x[p] and _x[p] >= mx and hx != _x[p] and _inside(hx if hy < my else qx, hy, mx, my, qx if hy < my else hx, hy, _x[p], _y[p]):
				var slope := absf(hy - _y[p]) / (hx - _x[p])
				if _locally_inside(p, hole) and (slope < best or (slope == best and (_x[p] > _x[m] or (_x[p] == _x[m] and _area(_prev[m], m, _prev[p]) < 0 and _area(_next[p], m, _next[m]) < 0)))):
					m = p
					best = slope
			p = _next[p]
			if p == stop:
				break
		return m

	func _valid_diagonal(a: int, b: int) -> bool:
		if _id[_next[a]] == _id[b] or _id[_prev[a]] == _id[b] or _crosses_any(a, b):
			return false
		if _locally_inside(a, b) and _locally_inside(b, a) and _middle_inside(a, b) and (_area(_prev[a], a, _prev[b]) != 0 or _area(a, _prev[b], b) != 0):
			return true
		return _same(a, b) and _area(_prev[a], a, _next[a]) > 0 and _area(_prev[b], b, _next[b]) > 0

	func _on_segment(p: int, q: int, r: int) -> bool:
		return _x[q] <= maxf(_x[p], _x[r]) and _x[q] >= minf(_x[p], _x[r]) and _y[q] <= maxf(_y[p], _y[r]) and _y[q] >= minf(_y[p], _y[r])

	func _crosses(p1: int, q1: int, p2: int, q2: int) -> bool:
		var o1 := signf(_area(p1, q1, p2))
		var o2 := signf(_area(p1, q1, q2))
		var o3 := signf(_area(p2, q2, p1))
		var o4 := signf(_area(p2, q2, q1))
		return (o1 != o2 and o3 != o4) or (o1 == 0 and _on_segment(p1, p2, q1)) or (o2 == 0 and _on_segment(p1, q2, q1)) or (o3 == 0 and _on_segment(p2, p1, q2)) or (o4 == 0 and _on_segment(p2, q1, q2))

	func _crosses_any(a: int, b: int) -> bool:
		var p := a
		while true:
			var n := _next[p]
			if _id[p] != _id[a] and _id[n] != _id[a] and _id[p] != _id[b] and _id[n] != _id[b] and _crosses(p, n, a, b):
				return true
			p = n
			if p == a:
				return false
		return false

	func _locally_inside(a: int, b: int) -> bool:
		if _area(_prev[a], a, _next[a]) < 0:
			return _area(a, b, _next[a]) >= 0 and _area(a, _prev[a], b) >= 0
		return _area(a, b, _prev[a]) < 0 or _area(a, _next[a], b) < 0

	func _middle_inside(a: int, b: int) -> bool:
		var px := (_x[a] + _x[b]) / 2
		var py := (_y[a] + _y[b]) / 2
		var inside := false
		var p := a
		while true:
			var n := _next[p]
			if (_y[p] > py) != (_y[n] > py) and _y[n] != _y[p] and px < ((_x[n] - _x[p]) * (py - _y[p])) / (_y[n] - _y[p]) + _x[p]:
				inside = not inside
			p = n
			if p == a:
				return inside
		return inside

	# Joins a and b with a bridge there and back; if they were in one ring it splits it in two.
	func _split(a: int, b: int) -> int:
		var a2 := _node(_id[a], Vector2.ZERO, -1)
		var b2 := _node(_id[b], Vector2.ZERO, -1)
		_x[a2] = _x[a]
		_y[a2] = _y[a]
		_x[b2] = _x[b]
		_y[b2] = _y[b]
		var an := _next[a]
		var bp := _prev[b]
		_next[a] = b
		_prev[b] = a
		_next[a2] = an
		_prev[an] = a2
		_next[b2] = a2
		_prev[a2] = b2
		_next[bp] = b2
		_prev[b2] = bp
		return b2
