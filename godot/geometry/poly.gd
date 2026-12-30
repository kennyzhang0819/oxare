class_name Poly
# Flat outlines, on the x-z plane as Vector2 lists (y holding z) or on a face: drawing them, cutting holes out of them
# and filling them in.


static func rect(w: float, d: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w / 2, -d / 2), Vector2(w / 2, -d / 2), Vector2(w / 2, d / 2), Vector2(-w / 2, d / 2)])


static func round_rect(w: float, h: float, r: float, c := Vector2.ZERO, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	r = maxf(0, minf(r, minf(w, h) / 2))
	for q: Array in [[1, -1, -PI / 2], [1, 1, 0.0], [-1, 1, PI / 2], [-1, -1, PI]]:
		var o := c + Vector2(q[0] * (w / 2 - r), q[1] * (h / 2 - r))
		for k in (steps + 1 if r > 0 else 1):
			out.push_back(o + Vector2.from_angle(q[2] + (PI / 2) * k / steps) * r)
	return out


# A polygon with every corner rounded off `r` along its edges.
static func rounded(pts: PackedVector2Array, r: float, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var v := pts[i]
		var a := v + (pts[(i + n - 1) % n] - v).normalized() * r
		var b := v + (pts[(i + 1) % n] - v).normalized() * r
		for k in (steps + 1 if r > 0 else 1):
			var t := float(k) / steps
			out.push_back(a.lerp(v, t).lerp(v.lerp(b, t), t))
	return out


static func circle(c: Vector2, r: float, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		out.push_back(c + Vector2.from_angle(TAU * i / sides) * r)
	return out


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
# clockwise and holes anticlockwise (solid on the right): PlatformMesh and FloorMesh rely on it.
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
		outers.append_array(Geometry2D.intersect_polygons(island, outline))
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


# Triangles of a region (its outer loop, then holes) as indices into the loops laid end to end. The engine fills one
# outline, so each hole is first joined to the outer loop by the shortest cut that crosses nothing.
static func triangulate(loops: Array) -> PackedInt32Array:
	var all := PackedVector2Array()
	var rings: Array[PackedInt32Array] = []
	for loop: PackedVector2Array in loops:
		var ring := PackedInt32Array(range(all.size(), all.size() + loop.size()))
		# The cut runs in along the outline and back along the hole, so they must wind opposite ways.
		if not rings.is_empty() and Geometry2D.is_polygon_clockwise(loop) == Geometry2D.is_polygon_clockwise(loops[0]):
			ring.reverse()
		rings.append(ring)
		all.append_array(loop)
	var outline := rings[0]
	var left: Array[PackedInt32Array] = rings.slice(1)
	while not left.is_empty():
		var best := INF
		var cut := Vector3i(-1, 0, 0)
		for h in left.size():
			for i in left[h].size():
				for j in outline.size():
					var d := all[left[h][i]].distance_squared_to(all[outline[j]])
					if d < best and _clear(all, outline, left, all[left[h][i]], all[outline[j]]):
						best = d
						cut = Vector3i(h, i, j)
		if cut.x < 0:
			return PackedInt32Array()
		var hole := left[cut.x]
		left.remove_at(cut.x)
		var next := outline.slice(0, cut.z + 1)
		next.append_array(hole.slice(cut.y))
		next.append_array(hole.slice(0, cut.y + 1))
		next.append_array(outline.slice(cut.z))
		outline = next
	var pts := PackedVector2Array()
	for i in outline:
		pts.push_back(all[i])
	var out := Geometry2D.triangulate_polygon(pts)
	for k in out.size():
		out[k] = outline[out[k]]
	return out


static func _clear(all: PackedVector2Array, outline: PackedInt32Array, holes: Array[PackedInt32Array], a: Vector2, b: Vector2) -> bool:
	for ring: PackedInt32Array in [outline] + holes:
		for k in ring.size():
			var c := all[ring[k]]
			var d := all[ring[(k + 1) % ring.size()]]
			if c == a or c == b or d == a or d == b:
				continue
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
				return false
	return true
