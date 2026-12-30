class_name Shapes
# The solids and flat shapes props are built from, wound Godot's way (clockwise seen from outside). A picture lies on
# each face of a box, and on a cap, the whole of it once, its top toward +y (toward -z on a level face).

enum { PX = 1, NX = 2, PY = 4, NY = 8, PZ = 16, NZ = 32, ALL = 63 }
# Each face's normal, the way its picture runs to the right, and the way it runs down.
const FACES := {
	PX: [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)],
	NX: [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)],
	PY: [Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	NY: [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	PZ: [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, -1, 0)],
	NZ: [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, -1, 0)],
}
# Edges meeting at less than this are drawn as one smooth surface.
const CREASE := deg_to_rad(31)


class Surf:
	var pos := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func vert(v: Vector3, n: Vector3, t := Vector2.ZERO) -> int:
		pos.push_back(v)
		normal.push_back(n)
		uv.push_back(t)
		return pos.size() - 1

	func tri(a: int, b: int, c: int) -> void:
		idx.push_back(a)
		idx.push_back(b)
		idx.push_back(c)

	# Four corners in order round the face.
	func quad(a: int, b: int, c: int, d: int) -> void:
		tri(a, b, c)
		tri(a, c, d)

	# The same surface seen from its other side.
	func turned() -> Surf:
		var out := Surf.new()
		out.pos = pos
		out.normal = Transform3D(Basis.from_scale(-Vector3.ONE)) * normal
		out.uv = uv
		out.idx = Geo.flip(idx)
		return out

	func append(s: Surf, at: Transform3D) -> void:
		var base := pos.size()
		pos.append_array(at * s.pos)
		normal.append_array(Transform3D(at.basis) * s.normal)
		uv.append_array(s.uv)
		# A copy: packed arrays are shared, and a surface is often added more than once.
		var more := s.idx.duplicate()
		for i in more.size():
			more[i] += base
		idx.append_array(more)


static func box(size: Vector3, faces := ALL) -> Surf:
	var out := Surf.new()
	for f: int in FACES:
		if faces & f:
			var n: Vector3 = FACES[f][0]
			var u: Vector3 = FACES[f][1] / 2
			var d: Vector3 = FACES[f][2] / 2
			var c := n / 2
			out.quad(out.vert((c - u - d) * size, n, Vector2(0, 0)), out.vert((c + u - d) * size, n, Vector2(1, 0)), out.vert((c + u + d) * size, n, Vector2(1, 1)), out.vert((c - u + d) * size, n, Vector2(0, 1)))
	return out


# A flat w x h rectangle about the origin, facing +z.
static func rect(w: float, h: float) -> Surf:
	var out := Surf.new()
	var n := Vector3(0, 0, 1)
	out.quad(out.vert(Vector3(-w / 2, h / 2, 0), n, Vector2(0, 0)), out.vert(Vector3(w / 2, h / 2, 0), n, Vector2(1, 0)), out.vert(Vector3(w / 2, -h / 2, 0), n, Vector2(1, 1)), out.vert(Vector3(-w / 2, -h / 2, 0), n, Vector2(0, 1)))
	return out


# A box with every edge rounded by `r`. Each face's picture is laid by the length of its surface, wrapping half way
# round the edges; `tile` lays world-sized tiles on it instead, that many units to a picture.
static func rounded_box(size: Vector3, r: float, steps := 4, tile := 0.0) -> Surf:
	var out := Surf.new()
	r = minf(r, minf(size.x, minf(size.y, size.z)) / 2)
	var n := 2 * (steps + 1)
	# Along each axis of a face: how far the surface leans, 1 at the edge, and which half it is in.
	var lean := PackedFloat64Array()
	var part := PackedFloat64Array()
	for i in n:
		var near := mini(i, n - 1 - i)
		var s := -1.0 if i <= steps else 1.0
		lean.push_back(s * tan((PI / 4) * (1 - float(near) / steps)))
		part.push_back(s)
	for f: int in FACES:
		var fn: Vector3 = FACES[f][0]
		var fu: Vector3 = FACES[f][1]
		var fd: Vector3 = FACES[f][2]
		var hu := absf(fu.dot(size)) / 2 - r
		var hd := absf(fd.dot(size)) / 2 - r
		var hn := absf(fn.dot(size)) / 2 - r
		var au := PackedFloat64Array()
		var ad := PackedFloat64Array()
		for i in n:
			var near := (PI / 4) * r * float(mini(i, n - 1 - i)) / steps
			var lu := (PI / 2) * r + 2 * hu
			var ld := (PI / 2) * r + 2 * hd
			au.push_back((near if i <= steps else lu - near) / lu)
			ad.push_back((near if i <= steps else ld - near) / ld)
		var base := out.pos.size()
		for j in n:
			for i in n:
				var q := (fn + fu * lean[i] + fd * lean[j]).normalized()
				var v := fn * hn + fu * (part[i] * hu) + fd * (part[j] * hd) + q * r
				var t := Vector2(au[i], ad[j])
				if tile > 0:
					t = Vector2(v.x, -v.z) if absf(fn.y) > 0.5 else Vector2(v.z, -v.y) if absf(fn.x) > 0.5 else Vector2(v.x, -v.y)
					t /= tile
				out.vert(v, q, t)
		for j in n - 1:
			for i in n - 1:
				var a := base + j * n + i
				out.quad(a, a + 1, a + n + 1, a + n)
	return out


# The side of an upright cylinder about the origin, its picture wrapped from angle `from` (0 at +z, toward +x) round `turn`.
static func tube_side(r: float, h: float, sides: int, from := 0.0, turn := TAU) -> Surf:
	var out := Surf.new()
	for i in sides + 1:
		var u := float(i) / sides
		var n := Vector3(sin(from + turn * u), 0, cos(from + turn * u))
		out.vert(n * r + Vector3(0, h / 2, 0), n, Vector2(u, 0))
		out.vert(n * r - Vector3(0, h / 2, 0), n, Vector2(u, 1))
	for i in sides:
		out.quad(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1)
	return out


# A level disc at the origin, facing up or down.
static func disc(r: float, sides: int, up := true) -> Surf:
	var out := Surf.new()
	var n := Vector3(0, 1 if up else -1, 0)
	var c := out.vert(Vector3.ZERO, n, Vector2(0.5, 0.5))
	for i in sides + 1:
		var a := TAU * i / sides * (1 if up else -1)
		out.vert(Vector3(cos(a), 0, sin(a)) * r, n, Vector2(0.5 + cos(a) / 2, 0.5 + sin(a) / 2))
	for i in sides:
		out.tri(c, c + 1 + i, c + 2 + i)
	return out


# A cylinder with both its caps, for one material all over.
static func cylinder(r: float, h: float, sides: int) -> Surf:
	var out := tube_side(r, h, sides)
	out.append(disc(r, sides, true), Transform3D(Basis.IDENTITY, Vector3(0, h / 2, 0)))
	out.append(disc(r, sides, false), Transform3D(Basis.IDENTITY, Vector3(0, -h / 2, 0)))
	return out


# A ball, or with `dome` its top half; `flat` squashes it upright.
static func ball(r: float, around := 48, down := 24, dome := false, flat := 1.0) -> Surf:
	var out := Surf.new()
	for j in down + 1:
		var a := (float(j) / down) * (PI / 2 if dome else PI)
		for i in around + 1:
			var u := (float(i) / around) * TAU
			var n := Vector3(-cos(u) * sin(a), cos(a), sin(u) * sin(a))
			out.vert(n * Vector3(r, r * flat, r), (n / Vector3(1, flat, 1)).normalized(), Vector2(float(i) / around, float(j) / down))
	for j in down:
		for i in around:
			var a := j * (around + 1) + i
			out.quad(a, a + 1, a + around + 2, a + around + 1)
	return out


# A surface of revolution through `profile` ([radius, y], listed outside in over the top), smooth along it. With `top`
# the picture lies on it seen from above, `top` its half width; else it wraps round, once from top to bottom.
static func revolve(profile: PackedVector2Array, sides: int, top := 0.0) -> Surf:
	var out := Surf.new()
	var m := profile.size()
	var lens := PackedFloat64Array([0.0])
	for j in range(1, m):
		lens.push_back(lens[j - 1] + profile[j].distance_to(profile[j - 1]))
	for j in m:
		var along := (profile[mini(j + 1, m - 1)] - profile[j]) + (profile[j] - profile[maxi(j - 1, 0)])
		var o := Vector2(along.y, -along.x).normalized()
		if profile[j].x < 1e-6:
			o = Vector2(0, signf(o.y))
		for i in sides + 1:
			var a := (float(i) / sides) * TAU
			var v := Vector3(profile[j].x * sin(a), profile[j].y, profile[j].x * cos(a))
			out.vert(v, Vector3(o.x * sin(a), o.y, o.x * cos(a)), Vector2(0.5 + v.x / (2 * top), 0.5 + v.z / (2 * top)) if top > 0 else Vector2(float(i) / sides, 1 - lens[j] / lens[m - 1]))
	for j in m - 1:
		for i in sides:
			var a := j * (sides + 1) + i
			out.quad(a + sides + 1, a + sides + 2, a + 1, a)
	return out


# A swept or revolved surface from geo.gd, smooth all over.
static func smooth(t: Geo.Tris) -> Surf:
	var out := Surf.new()
	out.pos = t.pos
	out.normal = t.normals()
	out.uv.resize(t.pos.size())
	out.idx = t.flipped()
	return out


# --- Flat outlines ---

static func round_rect(w: float, h: float, r: float, c := Vector2.ZERO, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	r = maxf(0, minf(r, minf(w, h) / 2))
	for q: Array in [[1, -1, -PI / 2], [1, 1, 0.0], [-1, 1, PI / 2], [-1, -1, PI]]:
		var o := c + Vector2(q[0] * (w / 2 - r), q[1] * (h / 2 - r))
		for k in (steps + 1 if r > 0 else 1):
			out.push_back(o + Vector2.from_angle(q[2] + (PI / 2) * k / steps) * r)
	return out


# A polygon with every corner rounded off `r` along its edges.
static func round_poly(pts: PackedVector2Array, r: float, steps := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var v := pts[i]
		var a := v + (pts[(i + n - 1) % n] - v).normalized() * r
		var b := v + (pts[(i + 1) % n] - v).normalized() * r
		for k in (steps + 1 if r > 0 else 1):
			var t := float(k) / steps
			out.push_back(a * ((1 - t) * (1 - t)) + v * (2 * t * (1 - t)) + b * (t * t))
	return out


static func circle(c: Vector2, r: float, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		out.push_back(c + Vector2.from_angle(TAU * i / sides) * r)
	return out


# An outline filled in, in the x-y plane facing +z, the outlines after the first cut out of it.
static func flat(contours: Array[PackedVector2Array]) -> Surf:
	var out := Surf.new()
	for c in contours:
		for v in c:
			out.vert(Vector3(v.x, v.y, 0), Vector3(0, 0, 1))
	var t := Poly.triangulate(contours)
	for i in range(0, t.size(), 3):
		var a := out.pos[t[i]]
		if (out.pos[t[i + 1]] - a).cross(out.pos[t[i + 2]] - a).z < 0:
			out.tri(t[i], t[i + 1], t[i + 2])
		else:
			out.tri(t[i], t[i + 2], t[i + 1])
	return out


static func patch(outline: PackedVector2Array) -> Surf:
	return flat([outline])


# The upright wall of an outline from z = 0 up to `h`, facing out of it, or into it for a hole's.
static func wall(outline: PackedVector2Array, h: float, hole := false) -> Surf:
	var out := Surf.new()
	var pts := outline.duplicate()
	if (_area(pts) < 0) != hole:
		pts.reverse()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		out.quad(out.vert(Vector3(a.x, a.y, h), n), out.vert(Vector3(a.x, a.y, 0), n), out.vert(Vector3(b.x, b.y, 0), n), out.vert(Vector3(b.x, b.y, h), n))
	return out


# A rectangular light strip `strip` wide, facing +z.
static func frame(w: float, h: float, strip: float) -> Surf:
	return flat([round_rect(w, h, 0), round_rect(w - 2 * strip, h - 2 * strip, 0)])


# The outline as a bar standing `depth` along z about the origin, both its rims rounded by `b` and the outline grown by
# as much, so it is `depth` + 2b long.
static func bar(outline: PackedVector2Array, depth: float, b: float, steps := 3) -> Surf:
	var out := Surf.new()
	var pts := outline.duplicate()
	if _area(pts) < 0:
		pts.reverse()
	var n := pts.size()
	# Each corner once if its edges run on smoothly, else once per edge: where it is, its outward way and how far that
	# carries it for the outline to grow by 1.
	var at := PackedVector2Array()
	var out_way := PackedVector2Array()
	var grow := PackedVector2Array()
	for i in n:
		var a := (pts[i] - pts[(i + n - 1) % n]).normalized()
		var c := (pts[(i + 1) % n] - pts[i]).normalized()
		var na := Vector2(a.y, -a.x)
		var nc := Vector2(c.y, -c.x)
		var g := (na + nc) / (1 + na.dot(nc))
		var same := absf(a.angle_to(c)) < CREASE
		for w: Vector2 in ([(na + nc).normalized()] if same else [na, nc]):
			at.push_back(pts[i])
			out_way.push_back(w)
			grow.push_back(g)
	var m := at.size()
	var rings: Array[int] = []
	for s: float in [1.0, -1.0]:
		for k in steps + 1:
			var t := (float(k) / steps if s > 0 else 1 - float(k) / steps) * (PI / 2)
			rings.append(out.pos.size())
			for i in m:
				var v := at[i] + grow[i] * (b * sin(t))
				var o := out_way[i] * sin(t)
				out.vert(Vector3(v.x, v.y, s * (depth / 2 + b * cos(t))), Vector3(o.x, o.y, s * cos(t)))
	for k in rings.size() - 1:
		for i in m:
			var j := (i + 1) % m
			if at[i] != at[j]:
				out.quad(rings[k] + j, rings[k + 1] + j, rings[k + 1] + i, rings[k] + i)
	var cap := patch(pts)
	out.append(cap, Transform3D(Basis.IDENTITY, Vector3(0, 0, depth / 2 + b)))
	out.append(cap.turned(), Transform3D(Basis.IDENTITY, Vector3(0, 0, -depth / 2 - b)))
	return out


static func _area(pts: PackedVector2Array) -> float:
	var a := 0.0
	for i in pts.size():
		a += pts[i].cross(pts[(i + 1) % pts.size()])
	return a / 2


# --- Rounded solids ---

# The solid between two matching outlines, `a[i]` joined to `b[i]`, with every edge and corner rounded out by `r`.
static func rounded_solid(a: PackedVector3Array, b: PackedVector3Array, r: float, steps := 3) -> Surf:
	var out := Surf.new()
	var n := a.size()
	var pts := a.duplicate()
	pts.append_array(b)
	var middle := Vector3.ZERO
	for v in pts:
		middle += v / pts.size()
	var loops: Array[PackedInt32Array] = []
	var ends := [PackedInt32Array(), PackedInt32Array()]
	for i in n:
		ends[0].push_back(i)
		ends[1].push_back(n + i)
	loops.append_array(ends)
	for i in n:
		loops.append(PackedInt32Array([i, (i + 1) % n, n + (i + 1) % n, n + i]))
	# Each face moved out by r, and which faces meet at each edge and corner.
	var normals := PackedVector3Array()
	var edges := {}
	var corners: Array[PackedInt32Array] = []
	corners.resize(2 * n)
	for f in loops.size():
		var loop := loops[f]
		var normal := Vector3.ZERO
		for i in range(1, loop.size() - 1):
			normal += (pts[loop[i]] - pts[loop[0]]).cross(pts[loop[i + 1]] - pts[loop[0]])
		normal = normal.normalized()
		if normal.dot(pts[loop[0]] - middle) < 0:
			normal = -normal
			loop.reverse()
			loops[f] = loop
		normals.push_back(normal)
		var first := out.pos.size()
		for v in loop:
			out.vert(pts[v] + normal * r, normal)
			corners[v].push_back(f)
		for i in range(1, loop.size() - 1):
			out.tri(first, first + i + 1, first + i)
		for i in loop.size():
			var key := Vector2i(mini(loop[i], loop[(i + 1) % loop.size()]), maxi(loop[i], loop[(i + 1) % loop.size()]))
			if not edges.has(key):
				edges[key] = PackedInt32Array()
			edges[key].push_back(f)
	# Rolls each edge from one of its faces to the other, then closes each corner over the arcs that end there.
	var arcs := {}
	for key: Vector2i in edges:
		var fa: int = edges[key][0]
		var fb: int = edges[key][1]
		var arc := PackedVector3Array()
		var k := maxi(1, ceili(normals[fa].angle_to(normals[fb]) / (PI / 2) * steps))
		for i in k + 1:
			arc.push_back(normals[fa].slerp(normals[fb], float(i) / k))
		arcs[Vector3i(key.x, mini(fa, fb), maxi(fa, fb))] = arc
		arcs[Vector3i(key.y, mini(fa, fb), maxi(fa, fb))] = arc
		var along := pts[key.y] - pts[key.x]
		var turned := normals[fa].cross(normals[fb]).dot(along) > 0
		for i in k:
			var q: Array[int] = []
			for v: Array in [[key.x, i], [key.x, i + 1], [key.y, i + 1], [key.y, i]]:
				q.append(out.vert(pts[v[0]] + arc[v[1]] * r, arc[v[1]]))
			if turned:
				out.quad(q[3], q[2], q[1], q[0])
			else:
				out.quad(q[0], q[1], q[2], q[3])
	for v in pts.size():
		var fs := corners[v]
		var peak := Vector3.ZERO
		for f in fs:
			peak += normals[f]
		peak = peak.normalized()
		for i in fs.size():
			for j in range(i + 1, fs.size()):
				var arc: PackedVector3Array = arcs.get(Vector3i(v, mini(fs[i], fs[j]), maxi(fs[i], fs[j])), PackedVector3Array())
				for k in arc.size() - 1:
					var c := out.vert(pts[v] + peak * r, peak)
					var p := out.vert(pts[v] + arc[k] * r, arc[k])
					var q := out.vert(pts[v] + arc[k + 1] * r, arc[k + 1])
					if (arc[k] - peak).cross(arc[k + 1] - peak).dot(peak) > 0:
						out.tri(c, q, p)
					else:
						out.tri(c, p, q)
	return out
