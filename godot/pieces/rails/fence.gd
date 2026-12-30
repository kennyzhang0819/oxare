@tool
class_name Fence
extends PathPiece
# A low handrail along its curve, which lies on the surface, turned down into it at both ends: a steel rail on slim black
# posts, and a wire of light strung through them.

const HEIGHT := 0.6
const _FOOT := 0.1
const _BEND := 0.2
const _POSTS := 2.0
const _WIRE := 0.32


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
	var foot := PathRings.along(curve, corner_radius)
	# Only where the ball never gets: under the rail, set in from its face.
	for q in spots(foot, _POSTS, _POSTS / 2 if ends else 0.0):
		m.put(Surf.cylinder(0.04, HEIGHT, 10), Paint.BLACK, q.c + up / 2)
	m.add(Surf.smooth(Geo.sweep_tube(PathRings.along(curve, corner_radius, Vector3(0, _WIRE, 0)), 0.016, false, 6)), Paint.LIGHT)
	Made.mesh(self, m.mesh())
