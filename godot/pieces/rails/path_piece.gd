@tool
@abstract
class_name PathPiece
extends Path3D
# A piece built along its curve, drawn with the editor's own path tools. A point with no handles is a corner, and is
# rounded off by itself.

# Beziers follow a quarter circle best with handles this share of its radius.
const _QUARTER := 0.5523

## Radius its corners are rounded to where two straight stretches meet.
@export_range(0, 20, 0.1, "or_greater") var corner_radius := 0.0:
	set(v):
		corner_radius = v
		Made.again(self)

@onready var body: AnimatableBody3D = $Body


func _init() -> void:
	if curve == null:
		curve = Curve3D.new()
		curve.add_point(Vector3.ZERO)
		curve.add_point(Vector3(0, 0, -12))


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		curve_changed.connect(_build)


func _build() -> void:
	Made.clear(self)
	Made.clear(body)
	if curve and curve.point_count > 1:
		_make()


@abstract func _make() -> void


# The curve with its start, its end or both turned straight down round a bend of radius `r` and `drop` deep.
static func with_feet(of: Curve3D, start: bool, end: bool, drop: float, r: float, up := Vector3.ZERO) -> Curve3D:
	var out := Curve3D.new()
	var down := Vector3.DOWN
	var legs: Array[PackedVector3Array] = []
	for k in of.point_count - 1:
		var a := of.get_point_position(k) + up
		var b := of.get_point_position(k + 1) + up
		legs.append(PackedVector3Array([a, a + of.get_point_out(k), b + of.get_point_in(k + 1), b]))
	var first := legs[0][0]
	var last := legs[-1][3]
	if start:
		legs[0] = _cut(legs[0], r)
		var way := _way(legs[0])
		out.add_point(first + down * drop)
		out.add_point(first + down * r, Vector3.ZERO, -down * r * _QUARTER)
		out.add_point(legs[0][0], -way * r * _QUARTER)
	else:
		out.add_point(first)
	if end:
		legs[-1].reverse()
		legs[-1] = _cut(legs[-1], r)
		legs[-1].reverse()
	for leg in legs:
		out.set_point_out(out.point_count - 1, leg[1] - leg[0])
		out.add_point(leg[3], leg[2] - leg[3])
	if end:
		var tail := legs[-1].duplicate()
		tail.reverse()
		out.set_point_out(out.point_count - 1, -_way(tail) * r * _QUARTER)
		out.add_point(last + down * r, -down * r * _QUARTER)
		out.add_point(last + down * drop)
	return out


# The way a stretch, as its four Bezier points, sets off.
static func _way(leg: PackedVector3Array) -> Vector3:
	for k in range(1, 4):
		if leg[k].distance_to(leg[0]) > 1e-5:
			return (leg[k] - leg[0]).normalized()
	return Vector3.FORWARD


# A stretch without its first `length`, which must be short of all of it.
static func _cut(leg: PackedVector3Array, length: float) -> PackedVector3Array:
	var straight := leg[1] == leg[0] and leg[2] == leg[3]
	if straight:
		var from := leg[0].move_toward(leg[3], minf(length, leg[0].distance_to(leg[3]) / 2))
		return PackedVector3Array([from, from, leg[3], leg[3]])
	var t := 0.0
	var gone := 0.0
	while gone < length and t < 0.5:
		gone += leg[0].bezier_interpolate(leg[1], leg[2], leg[3], t).distance_to(leg[0].bezier_interpolate(leg[1], leg[2], leg[3], t + 0.002))
		t += 0.002
	# Split where that is, keeping the far part.
	var ab := leg[0].lerp(leg[1], t)
	var bc := leg[1].lerp(leg[2], t)
	var cd := leg[2].lerp(leg[3], t)
	return PackedVector3Array([ab.lerp(bc, t).lerp(bc.lerp(cd, t), t), bc.lerp(cd, t), cd, leg[3]])
