@tool
class_name Chute
extends PathPiece
# Half a Tube's cage, open above, that the ball can ride up the sides of. Its curve is the line its
# floor runs along.

const RADIUS := 1.1
const _WALL := 0.1
# How far up either side it goes, from straight down.
const _REACH := deg_to_rad(82)
const _STEPS := 20
const _HOOPS := 1.3


func _make() -> void:
	var rings := PathRings.along(curve, corner_radius, Vector3(0, RADIUS, 0))
	if rings.size() < 2:
		return
	var inside := _arc(RADIUS, 1)
	var outside := _arc(RADIUS + _WALL, -1)
	var skin := Geo.sweep_strip(rings, inside)
	var back := Geo.sweep_strip(rings, outside)
	var lips: Array[Geo.Tris] = []
	for k: int in [0, 1]:
		var a := inside[-1 if k else 0]
		var b := outside[0 if k else -1]
		lips.append(Geo.sweep_strip(rings, PackedVector2Array([a, b] if k else [b, a])))
	for t: Geo.Tris in [skin, back] + lips:
		Made.shape(body, Made.surface(t))
	Made.mesh(self, Model.drawn(_draw.bind(rings)))


func _draw(m: Model, rings: Array[Geo.Ring]) -> void:
	var n := 2 * Machined.steps(_REACH * RADIUS, 0.2)
	for k in n + 1:
		var a := lerpf(-_REACH, _REACH, float(k) / n)
		var wire := 0.035 if k in [0, n] else Machined.ROD
		# The one its floor runs along is lit.
		m.add(Surf.smooth(Geo.sweep_tube(beside(rings, sin(a) * (RADIUS + wire), -cos(a) * (RADIUS + wire)), wire, false, 8)), Paint.LIGHT if 2 * k == n else Paint.WHITE if k in [0, n] else Paint.IRON)
	var bow := PackedVector3Array()
	for k in _STEPS + 1:
		var a := lerpf(-_REACH, _REACH, float(k) / _STEPS)
		bow.push_back(Vector3(sin(a), -cos(a), 0) * (RADIUS + 2 * Machined.ROD + 0.03))
	var hoop := Machined.bent(bow, 0.04)
	var ribs := spots(rings, _HOOPS, 0.05)
	var level := Geo.rail_sides(ribs)
	for i in ribs.size():
		m.add(hoop, Paint.WHITE, Transform3D(Basis(level[i], level[i].cross(ribs[i].d), -ribs[i].d), ribs[i].c))


# Its cross-section at a radius, as [side, up] from the axis: from the left lip under to the right one, or back.
static func _arc(r: float, way: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in _STEPS + 1:
		var a := lerpf(-_REACH, _REACH, float(k) / _STEPS) * way
		out.push_back(Vector2(sin(a), -cos(a)) * r)
	return out
