class_name CurveStrip
# A curve laid along its centre line, `length` long from its first end (local +x) round to its other: a short straight, an
# arc and a short straight. at(u, r) is the local point u along it and r out from the corner it turns round; along() maps
# a local point back to u.

const STRAIGHT := 2.0
const SEGMENTS := 24

var inner: float
var outer: float
var middle: float
var straight: float
var radius: float
var sweep: float
var arc: float
var length: float
var _cos: float
var _sin: float


func _init(from: float, to: float, degrees: float) -> void:
	inner = from
	outer = to
	middle = (inner + outer) / 2
	straight = minf(STRAIGHT, maxf(0, inner))
	radius = middle - straight
	sweep = deg_to_rad(degrees)
	arc = radius * sweep
	length = 2 * straight + arc
	_cos = cos(sweep)
	_sin = sin(sweep)


func at(u: float, r: float) -> Vector2:
	var s := straight
	if u <= s:
		return Vector2(r, -u)
	if u >= s + arc:
		var e := u - s - arc
		return Vector2(s + (r - s) * _cos - e * _sin, -s - (r - s) * _sin - e * _cos)
	var a := (u - s) / radius
	return Vector2(s + (r - s) * cos(a), -s - (r - s) * sin(a))


# The way it heads at its far end.
func heading() -> Vector2:
	return Vector2(-_sin, -_cos)


# The nearest of the three runs, each clamped to its own length: past a half turn the straights share the arc's open
# quarter, so a half-plane test can't tell them apart.
func along(v: Vector2) -> float:
	var s := straight
	var d := v - Vector2(s, -s)
	var a := atan2(-d.y, d.x)
	if a < 0:
		a += TAU
	var us := [clampf(-v.y, 0, s), s + radius * minf(sweep, a), s + arc + clampf(-d.x * _sin - d.y * _cos, 0, s)]
	var rs := [clampf(v.x, inner, outer), clampf(s + d.length(), inner, outer), clampf(s + d.x * _cos - d.y * _sin, inner, outer)]
	var best := 0.0
	var near := INF
	for i in 3:
		var off := at(us[i], rs[i]).distance_to(v)
		if off < near - 1e-6:
			near = off
			best = us[i]
	return best


# Places along it to break it at: its ends, both ends of its arc, and `n` even steps to a quarter turn round the arc.
func stations(n := SEGMENTS) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	if straight > 0:
		out.push_back(0)
	var steps := roundi(n * sweep / (PI / 2))
	for i in steps + 1:
		out.push_back(straight + (arc * i) / steps)
	if straight > 0:
		out.push_back(length)
	return out
