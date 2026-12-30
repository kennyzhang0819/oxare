@tool
class_name Fence
extends PathPiece
# A low rail along its curve, which lies on the surface, turned down into it at both ends. Its light strip is on the right
# as it runs, so run it clockwise round a platform.

const HEIGHT := 0.6
const _FOOT := 0.1
const _BEND := 0.2


func _make() -> void:
	var up := Vector3(0, HEIGHT, 0)
	var ends := not curve.closed
	var line := with_feet(curve, ends, ends, HEIGHT + _FOOT, _BEND, up)
	line.closed = curve.closed
	var rings := PathRings.along(line, corner_radius)
	if rings.size() < 2:
		return
	for k in rings.size() - 1:
		var a := rings[k].c
		var d := rings[k + 1].c - a
		if d.length() > 1e-6:
			Made.shape(body, Made.capsule(Rails.RADIUS, d.length() + 2 * Rails.RADIUS), Transform3D(Geo.upright(d.normalized()), a + d / 2))
	var m := Model.new()
	m.add(Surf.smooth(Geo.rail_sweep(rings, 0, Rails.RADIUS, 16, 0)), Paint.WHITE)
	var top := _trimmed(PathRings.along(curve, corner_radius, up), 0.25)
	if top.size() > 1:
		m.add(Surf.smooth(Geo.rail_sweep(top, Rails.RADIUS + Paint.OFF - 0.025, 0.025, 6, 0)), Paint.GLOW_CYAN)
	Made.mesh(self, m.mesh())


# `rings` with `cut` of their length taken off each end.
static func _trimmed(rings: Array[Geo.Ring], cut: float) -> Array[Geo.Ring]:
	var out: Array[Geo.Ring] = []
	var at := PackedFloat64Array([0.0])
	for i in range(1, rings.size()):
		at.push_back(at[i - 1] + rings[i].c.distance_to(rings[i - 1].c))
	if at[-1] <= 2 * cut:
		return out
	for t: float in [cut, at[-1] - cut]:
		var i := clampi(at.bsearch(t), 1, at.size() - 1)
		out.append(Geo.Ring.new(rings[i - 1].c.lerp(rings[i].c, inverse_lerp(at[i - 1], at[i], t)), rings[i].d))
	for i in range(rings.size() - 1, -1, -1):
		if at[i] > cut and at[i] < at[-1] - cut:
			out.insert(1, rings[i])
	return out
