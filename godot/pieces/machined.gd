class_name Machined
# The stock every piece is built from, so that they all look like one set: thin bars an even step apart. What is only in
# the way is all dark, and has no light in it. What the ball can use is white and lit.

# How thick a flat bar is, the radius of a round one, and how far it is from one to the next.
const BAR := 0.06
const ROD := 0.028
const STEP := 0.28
# How high the black foot is that a piece which stays put stands on.
const FOOT := 0.12
# How far an upright blade is turned.
const _TURN := deg_to_rad(38)


# How many steps fill a length.
static func steps(length: float, step := STEP) -> int:
	return maxi(1, roundi(length / step))


# In the way: a row of upright blades standing at the origin, along x, between a black foot and a thin rail.
static func barrier(m: Model, size: Vector3, foot := FOOT) -> void:
	var rail := 0.06
	m.put(Surf.rounded_box(Vector3(size.x, foot, size.z), 0.025, 1), Paint.BLACK, Vector3(0, foot / 2, 0))
	m.put(Surf.rounded_box(Vector3(size.x, rail, size.z * 0.5), 0.02, 1), Paint.IRON, Vector3(0, size.y - rail / 2, 0))
	var h := size.y - foot - rail
	var blade := Surf.rounded_box(Vector3(BAR * 0.8, h, size.z * 0.94), 0.02, 1)
	var span := size.x - minf(0.36, size.z)
	var n := steps(span)
	for k in n + 1:
		m.add(blade, Paint.IRON, Transform3D(Basis(Vector3.UP, _TURN), Vector3(lerpf(-span / 2, span / 2, float(k) / n), foot + h / 2, 0)))


# In the way: upright blades from `low` to `high` all round an oblong about the y axis, just inside it.
static func blades_round(m: Model, size: Vector2, low: float, high: float, deep: float) -> void:
	var blade := Surf.rounded_box(Vector3(BAR * 0.8, high - low, deep), 0.02, 1)
	var span := size - Vector2(deep, deep)
	for side in 4:
		var b := Basis(Vector3.UP, side * PI / 2)
		var along := span[side % 2]
		var n := steps(along)
		# The last on a side is the first on the next.
		for k in n:
			m.add(blade, Paint.IRON, Transform3D(b * Basis(Vector3.UP, _TURN if k else PI / 4), b * Vector3(lerpf(-along / 2, along / 2, float(k) / n), 0, span[1 - side % 2] / 2) + Vector3(0, (low + high) / 2, 0)))


# A square hoop of flat bars, lying level at height `y`.
static func square(m: Model, size: Vector2, y: float, t: float, paint: Material) -> void:
	for s: float in [-1.0, 1.0]:
		m.put(Surf.rounded_box(Vector3(size.x, t, t), t * 0.25, 1), paint, Vector3(0, y, s * (size.y - t) / 2))
		m.put(Surf.rounded_box(Vector3(t, t, size.y - 2 * t), t * 0.25, 1), paint, Vector3(s * (size.x - t) / 2, y, 0))


# A cage about the origin with thin bars on all six sides, and a core of light hanging in it: what the ball can push. Its
# bars run along `axis`, but for its two ends.
static func lantern(m: Model, size: Vector3, axis := 1) -> void:
	var least := minf(size.x, minf(size.y, size.z))
	var t := clampf(least * 0.085, 0.05, 0.1)
	var a := (axis + 1) % 3
	var b := (axis + 2) % 3
	# The twelve edges.
	for of in 3:
		var p := (of + 1) % 3
		var q := (of + 2) % 3
		var edge := Vector3.ONE * t
		edge[of] = size[of] - (0.0 if of == axis else 2 * t)
		for i: float in [-1.0, 1.0]:
			for j: float in [-1.0, 1.0]:
				var at := Vector3.ZERO
				at[p] = i * (size[p] - t) / 2
				at[q] = j * (size[q] - t) / 2
				m.put(Surf.rounded_box(edge, t * 0.25, 1), Paint.WHITE, at)
	# Rods along its sides, and across its ends.
	for run: Array in [[axis, a, b], [axis, b, a], [a, b, axis]]:
		var rod := Vector3.ZERO
		rod[run[0]] = size[run[0]] / 2 - t / 2
		var wide: float = size[run[1]] - t
		var n := steps(wide)
		for k in range(1, n):
			for s: float in [-1.0, 1.0]:
				var at := Vector3.ZERO
				at[run[1]] = lerpf(-wide / 2, wide / 2, float(k) / n)
				at[run[2]] = s * (size[run[2]] / 2 - ROD - 0.004)
				m.add(rod_between(at - rod, at + rod, ROD, 8), Paint.WHITE)
	var half := Vector3.ZERO
	half[axis] = size[axis] / 2 - t
	m.add(rod_between(-half, half, least * 0.035, 12), Paint.LIGHT)
	for s: float in [-1.0, 1.0]:
		m.add(rod_between(half * s, half * s * 0.72, least * 0.09, 20), Paint.BLACK)


# Rods round the y axis between two hoops, from `low` to `high`, wrung round by `turn` on the way: with one it draws in at
# the waist.
static func rods_round(m: Model, radius: float, low: float, high: float, n: int, turn := 0.0, paint: Material = Paint.WHITE) -> void:
	for k in n:
		var a := k * TAU / n
		m.add(rod_between(Vector3(sin(a) * radius, low, cos(a) * radius), Vector3(sin(a + turn) * radius, high, cos(a + turn) * radius), ROD, 8), paint)


static func hoop(radius: float, wire := 0.034, sides := 48) -> Surf:
	return Surf.smooth(Geo.torus(radius, wire, 8, sides))


# A coil spring round the y axis from `low` to `high`: what throws the ball back.
static func coil(radius: float, wire: float, low: float, high: float, turns: float) -> Surf:
	var pts := PackedVector3Array()
	var n := ceili(turns * 36)
	for k in n + 1:
		var a := turns * TAU * k / n
		pts.push_back(Vector3(sin(a) * radius, lerpf(low, high, float(k) / n), cos(a) * radius))
	return bent(pts, wire)


# A round bar bent smoothly along a line of points.
static func bent(pts: PackedVector3Array, r: float, sides := 8) -> Surf:
	return Surf.smooth(Geo.sweep_tube(_line(pts), r, false, sides))


# The same, with how far along it each part is in UV.x, counted on from `from`: for light to run along (Paint.POWER).
static func measured(pts: PackedVector3Array, r: float, from := 0.0, sides := 8) -> Surf:
	return lengthwise(_line(pts), r, from, sides)


static func lengthwise(rings: Array[Geo.Ring], r: float, from := 0.0, sides := 8) -> Surf:
	var out := Surf.smooth(Geo.sweep_tube(rings, r, false, sides))
	var at := PathPiece.lengths(rings)
	for i in out.uv.size():
		out.uv[i] = Vector2(from + at[floori(float(i) / sides)], 0)
	return out


static func _line(pts: PackedVector3Array) -> Array[Geo.Ring]:
	var out: Array[Geo.Ring] = []
	var last := pts.size() - 1
	for i in last + 1:
		out.append(Geo.Ring.new(pts[i], (pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]).normalized()))
	return out


# A round grille with its top at y 0: blades from the rim in to a hub, half as many from every ring in to the next, so they
# never crowd. Three of them are lit.
static func grille(m: Model, radius: float, hub: float, deep := 0.16) -> void:
	var out := radius
	var n := 3 * maxi(4, roundi(TAU * out / STEP / 3))
	while out > hub + 0.05:
		var to := maxf(hub, out / 2)
		if to < hub * 1.5:
			to = hub
		m.put(Surf.band(to + 0.03, to - 0.03, deep, 72), Paint.BLACK, Vector3(0, -deep / 2 - 0.004, 0))
		var blade := Surf.rounded_box(Vector3(BAR, deep, out - to), 0.012, 1)
		for k in n:
			var b := Basis(Vector3.UP, k * TAU / n)
			m.add(blade, Paint.WHITE, Transform3D(b, b * Vector3(0, -deep / 2, (out + to) / 2)))
		out = to
		n = 3 * maxi(3, n / 6)
	for k in 3:
		var b := Basis(Vector3.UP, k * TAU / 3)
		m.add(Surf.rect(0.03, radius - hub - 0.1), Paint.LIGHT, Transform3D(b * Surf.FLAT, b * Vector3(0, Paint.OFF, (radius + hub) / 2)))
	m.add(Surf.drum(hub, -deep, 0, 0.02, 48), Paint.BLACK)
	m.add(Surf.ring(hub * 0.72, hub * 0.72 - 0.035, 48), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))


# In the way: plates stacked along one axis, filling a box about the origin, with dark between them.
static func plates(m: Model, size: Vector3, axis: int) -> void:
	var gap := 0.08
	var n := maxi(2, steps(size[axis]))
	var one := size
	one[axis] = (size[axis] + gap) / n - gap
	for k in n:
		var at := Vector3.ZERO
		at[axis] = (one[axis] - size[axis]) / 2 + k * (one[axis] + gap)
		m.put(Surf.rounded_box(one, 0.025, 1), Paint.IRON, at)
	m.put(Surf.box(size - Vector3.ONE * 0.24), Paint.BLACK, Vector3.ZERO)


# A board standing up in x and y, `turn`ed as it lies: thin slats between two black rails.
static func slats(m: Model, size: Vector3, turn := Basis.IDENTITY) -> void:
	var rail := 0.1
	var gap := 0.08
	for x: float in [-1.0, 1.0]:
		m.add(Surf.rounded_box(Vector3(rail, size.y, size.z), 0.02, 1), Paint.BLACK, Transform3D(turn, turn * Vector3(x * (size.x - rail) / 2, 0, 0)))
	var n := steps(size.y)
	var pitch := size.y / n
	var slat := Surf.rounded_box(Vector3(size.x - 2 * rail, pitch - gap, size.z), 0.025, 1)
	for k in n:
		m.add(slat, Paint.WHITE, Transform3D(turn, turn * Vector3(0, (k + 0.5) * pitch - size.y / 2, 0)))


# A square cage along a line of points in a plane, `size` across and deep: what holds things up. `side` is square to the
# plane. Dark bars through dark hoops, and a black plate at each end.
static func strut(m: Model, pts: PackedVector3Array, size: Vector2, side: Vector3) -> void:
	var line := _line(pts)
	var thick := ROD * 1.3
	var out := size / 2 - Vector2.ONE * (thick + 0.015)
	var places: Array[Vector2] = []
	for s: float in [-1.0, 1.0]:
		var n := steps(2 * out.x)
		for k in n + 1:
			places.append(Vector2(lerpf(-out.x, out.x, float(k) / n), s * out.y))
		n = steps(2 * out.y)
		for k in range(1, n):
			places.append(Vector2(s * out.x, lerpf(-out.y, out.y, float(k) / n)))
	for v in places:
		var rod := PackedVector3Array()
		for q in line:
			rod.push_back(q.c + side * v.x + side.cross(q.d) * v.y)
		m.add(bent(rod, thick), Paint.IRON)
	var was := m.frame
	var hoops := PathPiece.spots(line, 1, 0.04)
	for i in hoops.size():
		var q := hoops[i]
		m.frame = was * Transform3D(Basis(side, q.d, side.cross(q.d)), q.c)
		if i in [0, hoops.size() - 1]:
			m.put(Surf.rounded_box(Vector3(size.x + 0.04, 0.09, size.y + 0.04), 0.02, 1), Paint.BLACK, Vector3.ZERO)
		else:
			square(m, size + Vector2(0.03, 0.03), 0, 0.055, Paint.BLACK)
	m.frame = was


# A spoked wheel lying at height `y`: thin spokes from a hoop in to a black hub. White with a ring of light on both its
# faces, or dark without.
static func wheel(m: Model, radius: float, y: float, hub: float, lit := true) -> void:
	var paint: Material = Paint.WHITE if lit else Paint.IRON
	m.put(hoop(radius - 0.045, 0.045), paint, Vector3(0, y, 0))
	var n := steps(TAU * radius, 1.4 * STEP)
	for k in n:
		var out := Vector3(sin(k * TAU / n), 0, cos(k * TAU / n))
		m.add(rod_between(out * hub * 0.9, out * (radius - 0.05), ROD, 8), paint, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)))
	m.add(Surf.drum(hub, y - 0.045, y + 0.045, 0.02), Paint.BLACK)
	if lit:
		m.put(Surf.band(hub * 0.72, hub * 0.72 - 0.04, 0.1, 48), Paint.LIGHT, Vector3(0, y, 0))


# A thin blade: an outline in x and y cut from a plate `t` thick, its middle at the origin.
static func blade(outline: PackedVector2Array, t: float) -> Surf:
	return Surf.bar(outline, maxf(t - 0.03, 0.005), 0.015, 1)


# A thin round bar from `a` to `b`.
static func rod_between(a: Vector3, b: Vector3, r: float, sides := 10) -> Surf:
	var out := Surf.new()
	out.append(Surf.cylinder(r, a.distance_to(b), sides), Transform3D(Geo.upright((b - a).normalized()), (a + b) / 2))
	return out
