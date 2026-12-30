class_name Machined
# What the pieces are put together from: thin steel plates and bars with dark between them, and a line of light at most.


# The twelve bars of a box standing at the origin, round a smaller dark block that hangs clear inside them with a line of
# light about its middle.
static func cage(m: Model, size: Vector3) -> void:
	var least := minf(size.x, minf(size.y, size.z))
	var t := clampf(least * 0.1, 0.05, 0.13)
	var half := (size - Vector3.ONE * t) / 2
	var middle := Vector3(0, size.y / 2, 0)
	for axis in 3:
		var a := (axis + 1) % 3
		var b := (axis + 2) % 3
		for p: float in [-1.0, 1.0]:
			for q: float in [-1.0, 1.0]:
				var bar := Vector3.ONE * t
				bar[axis] = size[axis] if axis == 1 else size[axis] - 2 * t
				var at := middle
				at[a] += p * half[a]
				at[b] += q * half[b]
				m.put(Surf.rounded_box(bar, t * 0.2, 1), Paint.WHITE, at)
	var core := size - Vector3.ONE * (2 * t + least * 0.14)
	var gap := core.y * 0.05
	var slab := Vector3(core.x, (core.y - gap) / 2, core.z)
	for s: float in [-1.0, 1.0]:
		m.put(Surf.rounded_box(slab, 0.04, 1), Paint.BLACK, middle + Vector3(0, s * (slab.y + gap) / 2, 0))
	m.put(Surf.box(Vector3(core.x - 0.05, gap, core.z - 0.05)), Paint.LIGHT, middle)


# Plates side by side along one axis, filling a box about the origin, with dark between them.
static func plates(m: Model, size: Vector3, axis: int, pitch: float, gap := 0.07, paint: Material = Paint.WHITE) -> void:
	var n := maxi(2, roundi(size[axis] / pitch))
	var one := size
	one[axis] = (size[axis] + gap) / n - gap
	for k in n:
		var at := Vector3.ZERO
		at[axis] = (one[axis] - size[axis]) / 2 + k * (one[axis] + gap)
		m.put(Surf.rounded_box(one, minf(0.03, one[axis] / 3), 1), paint, at)
	m.put(Surf.box(size - Vector3.ONE * 0.18), Paint.BLACK, Vector3.ZERO)


# A board standing up in x and y, `turn`ed as it lies: steel slats between two black rails.
static func slats(m: Model, size: Vector3, turn := Basis.IDENTITY) -> void:
	var rail := 0.14
	var gap := 0.07
	for x: float in [-1.0, 1.0]:
		m.add(Surf.rounded_box(Vector3(rail, size.y, size.z), 0.02, 1), Paint.BLACK, Transform3D(turn, turn * Vector3(x * (size.x - rail) / 2, 0, 0)))
	var n := maxi(1, roundi(size.y / 0.5))
	var pitch := size.y / n
	for k in n:
		m.add(Surf.rounded_box(Vector3(size.x - 2 * rail, pitch - gap, size.z), 0.025, 1), Paint.WHITE, Transform3D(turn, turn * Vector3(0, (k + 0.5) * pitch - size.y / 2, 0)))


# A thin blade: an outline in x and y cut from a plate `t` thick, its middle at the origin.
static func blade(outline: PackedVector2Array, t: float) -> Surf:
	return Surf.bar(outline, maxf(t - 0.03, 0.005), 0.015, 1)


# A thin round bar from `a` to `b`.
static func rod(a: Vector3, b: Vector3, r: float, sides := 10) -> Surf:
	var out := Surf.new()
	out.append(Surf.cylinder(r, a.distance_to(b), sides), Transform3D(Geo.upright((b - a).normalized()), (a + b) / 2))
	return out
