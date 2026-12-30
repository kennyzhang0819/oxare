class_name Geo
extends RefCounted
# Swept and revolved surfaces as plain arrays, drawn and solid alike. Faces wind anticlockwise seen
# from outside, as in the web version; soup() and flipped() turn them round for Godot.

# A ring of a sweep: centre `c`, its circle square to `d`, cut by the plane through `c` with normal `m`.
class Ring:
	var c: Vector3
	var d: Vector3
	var m: Vector3

	func _init(centre: Vector3, dir: Vector3, mitre: Vector3) -> void:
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

	# Every triangle's three corners in Godot's winding, as ConcavePolygonShape3D takes them.
	func soup() -> PackedVector3Array:
		var out := PackedVector3Array()
		out.resize(idx.size())
		for i in range(0, idx.size(), 3):
			out[i] = pos[idx[i]]
			out[i + 1] = pos[idx[i + 2]]
			out[i + 2] = pos[idx[i + 1]]
		return out

	func flipped() -> PackedInt32Array:
		return Geo.flip(idx)

	func normals() -> PackedVector3Array:
		return Geo.vertex_normals(pos, idx)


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
		var n := (pos[ib] - a).cross(pos[ic] - a)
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


# One rail of radius `r` running `offset` to the side of `rings`, as a `sides`-gon whose flat facets
# touch the true circle. A facet's middle faces `face` radians from straight up toward the rails' centre.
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
	# Wind every face outward: test one against the direction out from the axis.
	if rings.size() > 1:
		var a := out.pos[out.idx[0]]
		var n := (out.pos[out.idx[1]] - a).cross(out.pos[out.idx[2]] - a)
		if n.dot(a - (rings[0].c + side[0] * offset)) < 0:
			out.idx = flip(out.idx)
	return out


# Two rails `half` either side of `rings` as one line: out along the left, round a half circle at each
# closed end, back along the right.
static func rails_loop(rings: Array[Ring], half: float, close_a: bool, close_b: bool, steps := 12) -> Array[Ring]:
	var s := rail_sides(rings)
	var left: Array[Ring] = []
	var right: Array[Ring] = []
	for i in rings.size():
		var q := rings[i]
		left.append(Ring.new(q.c - s[i] * half, q.d, q.m))
		right.push_front(Ring.new(q.c + s[i] * half, -q.d, -q.m))
	var first := rings[0]
	var last := rings[rings.size() - 1]
	var out: Array[Ring] = []
	if close_a and close_b:
		out.append_array(left)
		out.append_array(_half_turn(last.c, last.d, half, steps))
		out.append_array(right)
		out.append_array(_half_turn(first.c, -first.d, half, steps))
		out.append(left[0])
	elif close_b:
		out.append_array(left)
		out.append_array(_half_turn(last.c, last.d, half, steps))
		out.append_array(right)
	else:
		out.append_array(right)
		out.append_array(_half_turn(first.c, -first.d, half, steps))
		out.append_array(left)
	return out


static func _half_turn(c: Vector3, h: Vector3, half: float, steps: int) -> Array[Ring]:
	var d := Vector3(h.x, 0, h.z).normalized()
	var side := Vector3(-d.z, 0, d.x)
	var out: Array[Ring] = []
	for k in range(1, steps):
		var a := (k * PI) / steps
		var t := side * sin(a) + d * cos(a)
		out.append(Ring.new(c - side * (cos(a) * half) + d * (sin(a) * half), t, t))
	return out


# Circles of radius `r` swept through `rings` as a triangle tube, its frame carried from ring to ring
# by the smallest turn so it never twists; `inward` winds the faces toward the axis.
static func sweep_tube(rings: Array[Ring], r: float, inward: bool, sides := 20) -> Tris:
	var out := Tris.new()
	var d0 := rings[0].d
	var n := (Vector3.UP - d0 * d0.y).normalized() if absf(d0.y) < 0.9 else d0.cross(Vector3.RIGHT).normalized()
	var prev := d0
	var ca := PackedFloat64Array()
	var sa := PackedFloat64Array()
	for j in sides:
		var a := (float(j) / sides) * TAU
		ca.push_back(cos(a) * r)
		sa.push_back(sin(a) * r)
	for ring in rings:
		var d := ring.d
		var axis := prev.cross(d)
		var s := axis.length()
		var c := prev.dot(d)
		if s > 1e-9:
			var k := axis / s
			n = (n * c + k.cross(n) * s + k * (k.dot(n) * (1.0 - c))).normalized()
		n = (n - d * d.dot(n)).normalized()
		var b := d.cross(n)
		var md := ring.m.dot(d)
		for j in sides:
			var off := n * ca[j] + b * sa[j]
			out.pos.push_back(ring.c + off - d * (ring.m.dot(off) / md))
		prev = d
	for i in rings.size() - 1:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			if inward:
				out.add_tri(a, a + sides, b)
				out.add_tri(b, a + sides, b + sides)
			else:
				out.add_tri(a, b, a + sides)
				out.add_tri(b, b + sides, a + sides)
	return out


# A thick-walled tube between two radii as convex blocks, one per ring pair per side. `r_in` must sit far
# enough out that each block's flat inner face clears the bore.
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


# A torus lying flat about the origin: ring radius `big`, tube radius `r`.
static func torus(big: float, r: float, tube_sides := 10, segments := 48) -> Tris:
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
			out.add_tri(a, b, a + 1)
			out.add_tri(b, b + 1, a + 1)
	return out


# torus() stood up round centre `c` with its axis along unit `d`.
static func ring_mesh(c: Vector3, d: Vector3, big: float, r: float, sides: int, segments: int) -> Tris:
	var out := torus(big, r, sides, segments)
	var f := Vector2(d.x, d.z).length()
	var u := Vector3(d.z / f, 0, -d.x / f) if f > 1e-6 else Vector3(1, 0, 0)
	var w := u.cross(d)
	for i in out.pos.size():
		var q := out.pos[i]
		out.pos[i] = c + u * q.x + d * q.y + w * q.z
	return out


# A surface of revolution through `profile` ([radius, y], listed outside in over the top, so faces wind
# outward). `seam` repeats the first column at the end, for texture seams; leave it off for physics.
static func revolve(profile: PackedVector2Array, sides: int, seam := false) -> Tris:
	var out := Tris.new()
	var cols := sides + 1 if seam else sides
	for v in profile:
		for i in cols:
			var a := (float(i) / sides) * TAU
			out.pos.push_back(Vector3(v.x * sin(a), v.y, v.x * cos(a)))
	for j in profile.size() - 1:
		for i in sides:
			var n := i + 1 if seam else (i + 1) % sides
			var a := j * cols + i
			var b := j * cols + n
			out.add_tri(a, b, a + cols)
			out.add_tri(b, b + cols, a + cols)
	return out


# The points of a small ball round each of `corners`: the cloud whose hull is the rounded solid.
static func rounded_cloud(corners: PackedVector3Array, r: float, segments := 16, rings := 8) -> PackedVector3Array:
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
