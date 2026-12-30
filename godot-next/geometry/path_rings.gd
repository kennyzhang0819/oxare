class_name PathRings
# The line a path piece is built along: its curve as rings, near enough together to roll along, with its sharp corners
# rounded off. A curve's points with handles are followed as they are.

const _STEP := 0.25
const _TURN := PI / 16
# Turns under this are float noise, not corners.
const _NO_TURN := deg_to_rad(2e-3)


# One stretch between two points of the curve.
class Leg:
	var a: Vector3
	var b: Vector3
	var c1: Vector3
	var c2: Vector3
	var straight: bool
	# The way it sets off and arrives.
	var from: Vector3
	var to: Vector3

	func _init(curve: Curve3D, k: int, up: Vector3) -> void:
		var next := (k + 1) % curve.point_count
		a = curve.get_point_position(k) + up
		b = curve.get_point_position(next) + up
		c1 = a + curve.get_point_out(k)
		c2 = b + curve.get_point_in(next)
		straight = c1 == a and c2 == b
		var ends := PackedVector3Array([a, c1, c2, b])
		from = _way(ends)
		ends.reverse()
		to = -_way(ends)

	static func _way(pts: PackedVector3Array) -> Vector3:
		for k in range(1, 4):
			if pts[k].distance_to(pts[0]) > 1e-5:
				return (pts[k] - pts[0]).normalized()
		return Vector3.FORWARD

	func at(t: float) -> Vector3:
		return a.bezier_interpolate(c1, c2, b, t)

	func way(t: float) -> Vector3:
		return a.bezier_derivative(c1, c2, b, t).normalized()


# `corner` is the radius its corners are rounded to where two straight stretches meet; `up` lifts the whole line.
static func along(curve: Curve3D, corner := 0.0, up := Vector3.ZERO) -> Array[Geo.Ring]:
	var out: Array[Geo.Ring] = []
	var legs: Array[Leg] = []
	for k in curve.point_count - (0 if curve.closed else 1):
		var leg := Leg.new(curve, k, up)
		if leg.a.distance_to(leg.b) > 1e-5:
			legs.append(leg)
	if legs.is_empty():
		return out
	var turns := PackedFloat64Array()
	var reach := _reaches(legs, corner, turns)
	out.append(Geo.Ring.new(legs[0].a, legs[0].from))
	for k in legs.size():
		var leg := legs[k]
		if not leg.straight:
			_follow(leg, out)
		if k == legs.size() - 1:
			out.append(Geo.Ring.new(leg.b, leg.to))
			break
		var next := legs[k + 1]
		if turns[k] < _NO_TURN:
			if not leg.straight or not next.straight:
				out.append(Geo.Ring.new(leg.b, leg.to))
		elif turns[k] > PI - 0.02:
			out.append(Geo.Ring.new(leg.b, leg.to))
			out.append(Geo.Ring.new(leg.b, next.from))
		elif reach[k] <= 0:
			out.append(Geo.Ring.new(leg.b, leg.to, (leg.to + next.from).normalized()))
		else:
			_round(leg, next, turns[k], reach[k], out)
	return out


# How far from each corner its rounding starts, shrunk where two would overlap on one stretch.
static func _reaches(legs: Array[Leg], corner: float, turns: PackedFloat64Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for k in legs.size() - 1:
		var turn := legs[k].to.angle_to(legs[k + 1].from)
		turns.push_back(turn)
		out.push_back(corner * tan(turn / 2) if turn >= _NO_TURN and turn < PI - 0.02 and legs[k].straight and legs[k + 1].straight else 0.0)
	for k in legs.size():
		var before := out[k - 1] if k > 0 else 0.0
		var after := out[k] if k < out.size() else 0.0
		var length := legs[k].a.distance_to(legs[k].b)
		if legs[k].straight and before + after > length:
			if k > 0:
				out[k - 1] = before * length / (before + after)
			if k < out.size():
				out[k] = after * length / (before + after)
	return out


# The rings between a curved stretch's ends.
static func _follow(leg: Leg, out: Array[Geo.Ring]) -> void:
	var length := 0.0
	var turn := 0.0
	for i in 16:
		length += leg.at(i / 16.0).distance_to(leg.at((i + 1) / 16.0))
		turn += leg.way((i + 0.01) / 16.0).angle_to(leg.way((i + 0.99) / 16.0))
	var n := maxi(2, maxi(ceili(length / _STEP), ceili(turn / _TURN)))
	for i in range(1, n):
		out.append(Geo.Ring.new(leg.at(float(i) / n), leg.way(float(i) / n)))


static func _round(leg: Leg, next: Leg, turn: float, reach: float, out: Array[Geo.Ring]) -> void:
	var start := leg.b - leg.to * reach
	out.append(Geo.Ring.new(start, leg.to))
	var radius := reach / tan(turn / 2)
	var side := (next.from - leg.to * leg.to.dot(next.from)).normalized()
	var centre := start + side * radius
	var n := maxi(2, ceili(turn / (PI / 16)))
	for i in range(1, n + 1):
		var a := turn * i / n
		out.append(Geo.Ring.new(centre - side * (radius * cos(a)) + leg.to * (radius * sin(a)), leg.to * cos(a) + side * sin(a)))
