class_name Surf
# A drawn surface as plain arrays, and the solids and flat shapes pieces are built from. Faces wind clockwise seen from
# outside. A picture lies on each face of a box, and on a cap, the whole of it once, its top toward +y (toward -z on a
# level face).

# Lies a shape made in the x-y plane down flat, facing up, its top toward -z.
const FLAT := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
# Lays a shape made upright, along y, along x.
const ALONG_X := Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK)
# Each face's normal, the way its picture runs to the right, and the way it runs down.
const _FACES: Array[Array] = [
	[Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN],
	[Vector3.LEFT, Vector3.BACK, Vector3.DOWN],
	[Vector3.UP, Vector3.RIGHT, Vector3.BACK],
	[Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
	[Vector3.BACK, Vector3.RIGHT, Vector3.DOWN],
	[Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN],
]
# Edges meeting at less than this are drawn as one smooth surface.
const _CREASE := deg_to_rad(31)

var pos := PackedVector3Array()
var normal := PackedVector3Array()
var uv := PackedVector2Array()
# The size in units of the face a corner is on, for boxes.
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()


func vert(v: Vector3, n: Vector3, t := Vector2.ZERO, face := Vector2.ZERO) -> int:
	pos.push_back(v)
	normal.push_back(n)
	uv.push_back(t)
	uv2.push_back(face)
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
	out.uv2 = uv2
	out.idx = Geo.flip(idx)
	return out


func append(s: Surf, at := Transform3D.IDENTITY) -> void:
	var base := pos.size()
	pos.append_array(at * s.pos)
	normal.append_array(Transform3D(at.basis) * s.normal)
	uv.append_array(s.uv)
	uv2.append_array(s.uv2)
	# A copy: packed arrays are shared, and a surface is often added more than once.
	var more := s.idx.duplicate()
	for i in more.size():
		more[i] += base
	idx.append_array(more)


# --- Solids ---

static func box(size: Vector3) -> Surf:
	var out := Surf.new()
	for f in _FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1] / 2
		var d: Vector3 = f[2] / 2
		var c := n / 2
		out.quad(out.vert((c - u - d) * size, n, Vector2(0, 0)), out.vert((c + u - d) * size, n, Vector2(1, 0)), out.vert((c + u + d) * size, n, Vector2(1, 1)), out.vert((c - u + d) * size, n, Vector2(0, 1)))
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
	for f in _FACES:
		var fn: Vector3 = f[0]
		var fu: Vector3 = f[1]
		var fd: Vector3 = f[2]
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
		var face := Vector2(PI / 2 * r + 2 * hu, PI / 2 * r + 2 * hd)
		for j in n:
			for i in n:
				var q := (fn + fu * lean[i] + fd * lean[j]).normalized()
				var v := fn * hn + fu * (part[i] * hu) + fd * (part[j] * hd) + q * r
				var t := Vector2(au[i], ad[j])
				if tile > 0:
					t = Vector2(v.x, -v.z) if absf(fn.y) > 0.5 else Vector2(v.z, -v.y) if absf(fn.x) > 0.5 else Vector2(v.x, -v.y)
					t /= tile
				out.vert(v, q, t, face)
		for j in n - 1:
			for i in n - 1:
				var a := base + j * n + i
				out.quad(a, a + 1, a + n + 1, a + n)
	return out


# The side of an upright cylinder about the origin, its picture wrapped from angle `from` (0 at +z, toward +x) round
# `turn`.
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
	var n := Vector3.UP if up else Vector3.DOWN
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


# An upright drum from `y0` up to `y1` with both its rims rounded by `rim`.
static func drum(r: float, y0: float, y1: float, rim := 0.05, sides := 48) -> Surf:
	var prof := PackedVector2Array()
	for k in 5:
		var a := (k / 4.0 - 1) * PI / 2
		prof.push_back(Vector2(r - rim + rim * cos(a), y0 + rim + rim * sin(a)))
	for k in 5:
		var a := k / 4.0 * PI / 2
		prof.push_back(Vector2(r - rim + rim * cos(a), y1 - rim + rim * sin(a)))
	var out := revolve(prof, sides)
	out.append(disc(r - rim, sides, true), Transform3D(Basis.IDENTITY, Vector3(0, y1, 0)))
	out.append(disc(r - rim, sides, false), Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)))
	return out


# A flat-sided hoop about the y axis: between two radii, `h` high, its middle at the origin.
static func band(outer: float, inner: float, h: float, sides := 48) -> Surf:
	var out := tube_side(outer, h, sides)
	out.append(tube_side(inner, h, sides).turned())
	var face := ring(outer, inner, sides)
	out.append(face, Transform3D(FLAT, Vector3(0, h / 2, 0)))
	out.append(face.turned(), Transform3D(FLAT, Vector3(0, -h / 2, 0)))
	return out


# A square column standing at the origin, `side` across, wrung round by `turn` on its way up.
static func twisted(side: float, h: float, turn: float, steps := 28) -> Surf:
	var out := Surf.new()
	var r := side / sqrt(2.0)
	for k in 4:
		for i in steps + 1:
			var t := float(i) / steps
			var a := k * PI / 2 + PI / 4 + turn * t
			var p := Vector3(sin(a) * r, h * t, cos(a) * r)
			var q := Vector3(sin(a + PI / 2) * r, h * t, cos(a + PI / 2) * r)
			# Square to its own edge and to the way each of its ends climbs.
			for v: Vector3 in [p, q]:
				var climb := Vector3(v.z, 0, -v.x) * turn / h + Vector3.UP
				out.vert(v, climb.cross(q - p).normalized() * -1.0, Vector2(0 if v == p else 1, 1 - t))
		var first := k * 2 * (steps + 1)
		for i in steps:
			var a := first + 2 * i
			out.quad(a + 2, a + 3, a + 1, a)
	for up: bool in [true, false]:
		var cap := PackedVector2Array()
		for k in 4:
			var a := k * PI / 2 + PI / 4 + (turn if up else 0.0)
			cap.push_back(Vector2(sin(a), -cos(a)) * r)
		var face := patch(cap)
		out.append(face if up else face.turned(), Transform3D(FLAT, Vector3(0, h if up else 0.0, 0)))
	return out


# A box about the origin with its eight corners sliced off, `cut` along each edge.
static func cut_box(size: Vector3, cut: float) -> Surf:
	var out := Surf.new()
	for f in _FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var d: Vector3 = f[2]
		var hu := absf(u.dot(size)) / 2
		var hd := absf(d.dot(size)) / 2
		var pts: Array[int] = []
		for q: Vector2 in [Vector2(cut - hu, -hd), Vector2(hu - cut, -hd), Vector2(hu, cut - hd), Vector2(hu, hd - cut), Vector2(hu - cut, hd), Vector2(cut - hu, hd), Vector2(-hu, hd - cut), Vector2(-hu, cut - hd)]:
			pts.append(out.vert(n * absf(n.dot(size)) / 2 + u * q.x + d * q.y, n))
		for i in range(1, 7):
			out.tri(pts[0], pts[i], pts[i + 1])
	return out


# The eight slices themselves, as faces.
static func cut_corners(size: Vector3, cut: float) -> Surf:
	var out := Surf.new()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var s := Vector3(x, y, z)
				var v := s * size / 2
				var n := s.normalized()
				var a := out.vert(v - Vector3(x * cut, 0, 0), n)
				var b := out.vert(v - Vector3(0, y * cut, 0), n)
				var c := out.vert(v - Vector3(0, 0, z * cut), n)
				if x * y * z > 0:
					out.tri(a, c, b)
				else:
					out.tri(a, b, c)
	return out


# The strip between two loops of as many points each, facing up or out.
static func between(outer: PackedVector3Array, inner: PackedVector3Array) -> Surf:
	var out := Surf.new()
	var n := outer.size()
	for i in n:
		var along := outer[(i + 1) % n] - outer[(i + n - 1) % n]
		var up := along.cross(inner[i] - outer[i]).normalized()
		if up.y < -1e-4:
			up = -up
		out.vert(outer[i], up)
		out.vert(inner[i], up)
	for i in n:
		var a := 2 * i
		var b := 2 * ((i + 1) % n)
		var facing := (out.pos[b] - out.pos[a]).cross(out.pos[b + 1] - out.pos[a]).dot(out.normal[a])
		if facing < 0:
			out.quad(a, b, b + 1, a + 1)
		else:
			out.quad(a, a + 1, b + 1, b)
	return out


# A ball, or with `dome` its top half; `squash` flattens it upright.
static func ball(r: float, around := 48, down := 24, dome := false, squash := 1.0) -> Surf:
	var out := Surf.new()
	for j in down + 1:
		var a := (float(j) / down) * (PI / 2 if dome else PI)
		for i in around + 1:
			var u := (float(i) / around) * TAU
			var n := Vector3(-cos(u) * sin(a), cos(a), sin(u) * sin(a))
			out.vert(n * Vector3(r, r * squash, r), (n / Vector3(1, squash, 1)).normalized(), Vector2(float(i) / around, float(j) / down))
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


# A swept or revolved surface from Geo, smooth all over.
static func smooth(t: Geo.Tris) -> Surf:
	var out := Surf.new()
	out.pos = t.pos
	out.normal = t.normals()
	out.uv.resize(t.pos.size())
	out.uv2.resize(t.pos.size())
	out.idx = t.idx
	return out


# --- Flat shapes, facing +z ---

# A w x h rectangle about the origin.
static func rect(w: float, h: float) -> Surf:
	var out := Surf.new()
	var n := Vector3.BACK
	out.quad(out.vert(Vector3(-w / 2, h / 2, 0), n, Vector2(0, 0)), out.vert(Vector3(w / 2, h / 2, 0), n, Vector2(1, 0)), out.vert(Vector3(w / 2, -h / 2, 0), n, Vector2(1, 1)), out.vert(Vector3(-w / 2, -h / 2, 0), n, Vector2(0, 1)))
	return out


# An outline filled in, the outlines after the first cut out of it.
static func flat(contours: Array[PackedVector2Array]) -> Surf:
	var out := Surf.new()
	for c in contours:
		for v in c:
			out.vert(Vector3(v.x, v.y, 0), Vector3.BACK)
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


# A rectangular light strip `strip` wide.
static func frame(w: float, h: float, strip: float) -> Surf:
	return flat([Poly.rect(w, h), Poly.rect(w - 2 * strip, h - 2 * strip)])


# An arrowhead pointing +y, `w` across and its arms `t` thick, its point at the origin.
static func arrow(w: float, t: float, slope := 0.6) -> Surf:
	var h := w / 2 * slope
	return patch(PackedVector2Array([Vector2(0, 0), Vector2(w / 2, -h), Vector2(w / 2, -h - t), Vector2(0, -t), Vector2(-w / 2, -h - t), Vector2(-w / 2, -h)]))


# A flat ring between two radii.
static func ring(outer: float, inner: float, sides := 48) -> Surf:
	return flat([Poly.circle(Vector2.ZERO, outer, sides), Poly.circle(Vector2.ZERO, inner, sides)])


# The upright wall of an outline from z = 0 up to `h`, facing out of it, or into it for a hole's.
static func wall(outline: PackedVector2Array, h: float, hole := false) -> Surf:
	var out := Surf.new()
	var pts := outline.duplicate()
	if (Poly.area(pts) < 0) != hole:
		pts.reverse()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		out.quad(out.vert(Vector3(a.x, a.y, h), n), out.vert(Vector3(a.x, a.y, 0), n), out.vert(Vector3(b.x, b.y, 0), n), out.vert(Vector3(b.x, b.y, h), n))
	return out


# --- Rounded solids ---

# The outline as a bar standing `depth` along z about the origin, both its rims rounded by `b` and the outline grown by
# as much, so it is `depth` + 2b long.
static func bar(outline: PackedVector2Array, depth: float, b: float, steps := 3) -> Surf:
	var out := Surf.new()
	var pts := outline.duplicate()
	if Poly.area(pts) < 0:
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
		var same := absf(a.angle_to(c)) < _CREASE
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


# The solid between two matching outlines, `a[i]` joined to `b[i]`, with every edge and corner rounded out by `r`.
static func rounded_solid(a: PackedVector3Array, b: PackedVector3Array, r: float, steps := 3) -> Surf:
	var out := Surf.new()
	var n := a.size()
	var pts := a.duplicate()
	pts.append_array(b)
	var middle := Vector3.ZERO
	for v in pts:
		middle += v / pts.size()
	var loops: Array[PackedInt32Array] = [PackedInt32Array(range(n)), PackedInt32Array(range(n, 2 * n))]
	for i in n:
		loops.append(PackedInt32Array([i, (i + 1) % n, n + (i + 1) % n, n + i]))
	# Each face moved out by r, and which faces meet at each edge and corner.
	var normals := PackedVector3Array()
	var edges := {}
	var corners: Array[PackedInt32Array] = []
	corners.resize(2 * n)
	for f in loops.size():
		var loop := loops[f]
		var face := Vector3.ZERO
		for i in range(1, loop.size() - 1):
			face += (pts[loop[i]] - pts[loop[0]]).cross(pts[loop[i + 1]] - pts[loop[0]])
		face = face.normalized()
		if face.dot(pts[loop[0]] - middle) < 0:
			face = -face
			loop.reverse()
			loops[f] = loop
		normals.push_back(face)
		var first := out.pos.size()
		for v in loop:
			out.vert(pts[v] + face * r, face)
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
		var turn := normals[fa].cross(normals[fb]).dot(along) > 0
		for i in k:
			var q: Array[int] = []
			for v: Array in [[key.x, i], [key.x, i + 1], [key.y, i + 1], [key.y, i]]:
				q.append(out.vert(pts[v[0]] + arc[v[1]] * r, arc[v[1]]))
			if turn:
				q.reverse()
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


# A rounded solid from corners listed in pairs, one from each of its two matching ends.
static func rounded_pairs(corners: PackedVector3Array, r: float) -> Surf:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in range(0, corners.size(), 2):
		a.push_back(corners[i])
		b.push_back(corners[i + 1])
	return rounded_solid(a, b, r)
