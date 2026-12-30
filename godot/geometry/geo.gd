class_name Geo
# Swept and revolved surfaces as plain arrays, for drawing and colliding alike. Faces wind clockwise seen from outside.

# A ring of a sweep: centre `c`, its circle square to `d`, cut by the plane through `c` with normal `m`.
class Ring:
	var c: Vector3
	var d: Vector3
	var m: Vector3

	func _init(centre: Vector3, dir: Vector3, mitre := dir) -> void:
		c = centre
		d = dir
		m = mitre


class Tris:
	var pos := PackedVector3Array()
	var idx := PackedInt32Array()

	func add_tri(a: int, b: int, c: int) -> void:
		idx.push_back(a)
		idx.push_back(b)
		idx.push_back(c)

	# Every triangle's three corners, as ConcavePolygonShape3D takes them.
	func soup() -> PackedVector3Array:
		var out := PackedVector3Array()
		out.resize(idx.size())
		for i in idx.size():
			out[i] = pos[idx[i]]
		return out

	func normals() -> PackedVector3Array:
		return Geo.vertex_normals(pos, idx)

	func moved(at: Transform3D) -> Tris:
		var out := Tris.new()
		out.pos = at * pos
		out.idx = idx
		return out


static func flip(idx: PackedInt32Array) -> PackedInt32Array:
	var out := idx.duplicate()
	for i in range(0, out.size(), 3):
		out[i + 1] = idx[i + 2]
		out[i + 2] = idx[i + 1]
	return out


# Area-weighted normals of an indexed mesh, for smooth shading across shared vertices.
static func vertex_normals(pos: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(pos.size())
	for i in range(0, idx.size(), 3):
		var ia := idx[i]
		var ib := idx[i + 1]
		var ic := idx[i + 2]
		var a := pos[ia]
		var n := (pos[ic] - a).cross(pos[ib] - a)
		out[ia] += n
		out[ib] += n
		out[ic] += n
	for i in out.size():
		out[i] = out[i].normalized()
	return out


# Each ring's level sideways direction; a ring running straight up or down takes its neighbour's.
static func rail_sides(rings: Array[Ring]) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(rings.size())
	var known := PackedByteArray()
	known.resize(rings.size())
	for i in rings.size():
		var d := rings[i].d
		var f := Vector2(d.x, d.z).length()
		if f > 1e-3:
			out[i] = Vector3(-d.z / f, 0, d.x / f)
			known[i] = 1
	for i in range(1, rings.size()):
		if not known[i] and known[i - 1]:
			out[i] = out[i - 1]
			known[i] = 1
	for i in range(rings.size() - 2, -1, -1):
		if not known[i] and known[i + 1]:
			out[i] = out[i + 1]
			known[i] = 1
	for i in rings.size():
		if not known[i]:
			out[i] = Vector3(1, 0, 0)
	return out


# One rail of radius `r` running `offset` to the side of `rings`, as a `sides`-gon whose flat facets touch the true
# circle. A facet's middle faces `face` radians from straight up toward the rails' centre.
static func rail_sweep(rings: Array[Ring], offset: float, r: float, sides: int, face: float) -> Tris:
	var out := Tris.new()
	var rr := r / cos(PI / sides)
	var inward := -1.0 if offset > 0 else 1.0
	var side := rail_sides(rings)
	var ca := PackedFloat64Array()
	var sa := PackedFloat64Array()
	for j in sides:
		var a := face + PI / sides + (j * TAU) / sides
		ca.push_back(cos(a) * rr)
		sa.push_back(sin(a) * rr * inward)
	for i in rings.size():
		var ring := rings[i]
		var d := ring.d
		var s := side[i]
		var n := s.cross(d)
		var c := ring.c + s * offset
		var md := ring.m.dot(d)
		for j in sides:
			var off := n * ca[j] + s * sa[j]
			out.pos.push_back(c + off - d * (ring.m.dot(off) / md))
	for i in rings.size() - 1:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			out.add_tri(a, b, a + sides)
			out.add_tri(b, b + sides, a + sides)
	# Which way round that came out depends on the side the rail is on.
	if rings.size() > 1:
		var a := out.pos[out.idx[0]]
		var n := (out.pos[out.idx[1]] - a).cross(out.pos[out.idx[2]] - a)
		if n.dot(a - (rings[0].c + side[0] * offset)) > 0:
			out.idx = flip(out.idx)
	return out


# Two rails `half` either side of `rings` as one line: out along the left, round a half circle at each closed end, back
# along the right.
static func rails_loop(rings: Array[Ring], half: float, close_a: bool, close_b: bool, steps := 12) -> Array[Ring]:
	var s := rail_sides(rings)
	var left: Array[Ring] = []
	var right: Array[Ring] = []
	for i in rings.size():
		var q := rings[i]
		left.append(Ring.new(q.c - s[i] * half, q.d, q.m))
		right.push_front(Ring.new(q.c + s[i] * half, -q.d, -q.m))
	var out: Array[Ring] = []
	var there := left if close_b else right
	var back := right if close_b else left
	var turn := rings[-1] if close_b else Ring.new(rings[0].c, -rings[0].d)
	out.append_array(there)
	out.append_array(_half_turn(turn.c, turn.d, half, steps))
	out.append_array(back)
	if close_a and close_b:
		out.append_array(_half_turn(rings[0].c, -rings[0].d, half, steps))
		out.append(left[0])
	return out


static func _half_turn(c: Vector3, h: Vector3, half: float, steps: int) -> Array[Ring]:
	var d := Vector3(h.x, 0, h.z).normalized()
	var side := Vector3(-d.z, 0, d.x)
	var out: Array[Ring] = []
	for k in range(1, steps):
		var a := (k * PI) / steps
		out.append(Ring.new(c - side * (cos(a) * half) + d * (sin(a) * half), side * sin(a) + d * cos(a)))
	return out


# Circles of radius `r` swept through `rings` as a triangle tube, its frame carried from ring to ring by the smallest
# turn so it never twists; `inward` faces the axis.
static func sweep_tube(rings: Array[Ring], r: float, inward: bool, sides := 20) -> Tris:
	var out := Tris.new()
	var prev := rings[0].d
	var n := (Vector3.UP - prev * prev.y).normalized() if absf(prev.y) < 0.9 else prev.cross(Vector3.RIGHT).normalized()
	for ring in rings:
		var d := ring.d
		if not prev.is_equal_approx(d):
			n = Quaternion(prev, d) * n
		n = (n - d * d.dot(n)).normalized()
		var b := d.cross(n)
		var md := ring.m.dot(d)
		for j in sides:
			var a := (float(j) / sides) * TAU
			var off := (n * cos(a) + b * sin(a)) * r
			out.pos.push_back(ring.c + off - d * (ring.m.dot(off) / md))
		prev = d
	for i in rings.size() - 1:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			if inward:
				out.add_tri(a, b, a + sides)
				out.add_tri(b, b + sides, a + sides)
			else:
				out.add_tri(a, a + sides, b)
				out.add_tri(b, a + sides, b + sides)
	return out


# A line of points, each so far to the side and so far up from a ring's centre, swept through `rings` as a strip. Its front
# is on the left of the line as it is listed, looking along the sweep. The strip stays upright: its sides are level.
static func sweep_strip(rings: Array[Ring], line: PackedVector2Array) -> Tris:
	var out := Tris.new()
	var side := rail_sides(rings)
	var n := line.size()
	for i in rings.size():
		var ring := rings[i]
		var up := side[i].cross(ring.d)
		var md := ring.m.dot(ring.d)
		for v in line:
			var off := side[i] * v.x + up * v.y
			out.pos.push_back(ring.c + off - ring.d * (ring.m.dot(off) / md))
	for i in rings.size() - 1:
		for j in n - 1:
			var a := i * n + j
			out.add_tri(a, a + n, a + 1)
			out.add_tri(a + 1, a + n, a + n + 1)
	return out


# A thick-walled tube between two radii as convex blocks, one per ring pair per side. `r_in` must sit far enough out
# that each block's flat inner face clears the bore.
static func tube_wall_blocks(rings: Array[Ring], r_in: float, r_out: float, sides := 20) -> Array[PackedVector3Array]:
	var inner := sweep_tube(rings, r_in, true, sides).pos
	var outer := sweep_tube(rings, r_out, false, sides).pos
	var out: Array[PackedVector3Array] = []
	for i in rings.size() - 1:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			out.append(PackedVector3Array([inner[a], outer[a], inner[b], outer[b], inner[a + sides], outer[a + sides], inner[b + sides], outer[b + sides]]))
	return out


# A torus round the origin with its axis along `axis`: ring radius `big`, tube radius `r`.
static func torus(big: float, r: float, tube_sides := 10, segments := 48, axis := Vector3.UP) -> Tris:
	var out := Tris.new()
	for j in tube_sides + 1:
		var v := (float(j) / tube_sides) * TAU
		var c := big + r * cos(v)
		for i in segments + 1:
			var u := (float(i) / segments) * TAU
			out.pos.push_back(Vector3(c * cos(u), r * sin(v), c * sin(u)))
	for j in tube_sides:
		for i in segments:
			var a := j * (segments + 1) + i
			var b := a + segments + 1
			out.add_tri(a, a + 1, b)
			out.add_tri(b, a + 1, b + 1)
	return out if axis == Vector3.UP else out.moved(Transform3D(upright(axis), Vector3.ZERO))


# A basis with its y axis along `d`, which must be a unit vector.
static func upright(d: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, d)) if d.y > -0.999999 else Basis(Vector3.RIGHT, PI)


# A surface of revolution through `profile` ([radius, y], listed outside in over the top).
static func revolve(profile: PackedVector2Array, sides: int) -> Tris:
	var out := Tris.new()
	for v in profile:
		for i in sides:
			var a := (float(i) / sides) * TAU
			out.pos.push_back(Vector3(v.x * sin(a), v.y, v.x * cos(a)))
	for j in profile.size() - 1:
		for i in sides:
			var a := j * sides + i
			var b := j * sides + (i + 1) % sides
			out.add_tri(a, a + sides, b)
			out.add_tri(b, a + sides, b + sides)
	return out


# The points of a small ball round each of `corners`: the cloud whose hull is the rounded solid.
static func rounded_cloud(corners: PackedVector3Array, r: float, segments := 8, rings := 4) -> PackedVector3Array:
	var ball := PackedVector3Array()
	for j in rings + 1:
		var t := (float(j) / rings) * PI
		for i in (1 if j == 0 or j == rings else segments):
			var u := (float(i) / segments) * TAU
			ball.push_back(Vector3(-cos(u) * sin(t), cos(t), sin(u) * sin(t)) * r)
	var out := PackedVector3Array()
	for c in corners:
		for b in ball:
			out.push_back(c + b)
	return out
