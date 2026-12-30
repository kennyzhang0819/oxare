@tool
class_name Chute
extends PathPiece
# A steel half-pipe in slim black ribs, open above, that the ball can ride up the sides of. Its curve is the line its
# floor runs along.

const RADIUS := 1.1
const _WALL := 0.1
# How far up either side it goes, from straight down.
const _REACH := deg_to_rad(82)
const _STEPS := 20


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
	var m := Model.new()
	m.add(Surf.smooth(skin), Paint.WHITE)
	m.add(Surf.smooth(back), Paint.IRON)
	for lip in lips:
		m.add(Surf.smooth(lip), Paint.LIGHT)
	var ribs := spots(rings, 1.6, 0.2)
	var level := Geo.rail_sides(ribs)
	for i in ribs.size():
		var bow: Array[Geo.Ring] = []
		for k in _STEPS + 1:
			var a := lerpf(-_REACH, _REACH, float(k) / _STEPS)
			bow.append(Geo.Ring.new(Vector3(sin(a), -cos(a), 0) * (RADIUS + _WALL), Vector3(cos(a), sin(a), 0)))
		m.add(Surf.smooth(Geo.sweep_tube(bow, 0.05, false, 8)), Paint.BLACK, Transform3D(Basis(level[i], level[i].cross(ribs[i].d), -ribs[i].d), ribs[i].c))
	# Its two ends, the cut through its wall.
	var cut := inside.duplicate()
	cut.append_array(outside)
	for end: int in [0, -1]:
		var ring := rings[end]
		var side := Geo.rail_sides(rings)[end]
		var face := Surf.patch(cut)
		m.add(face if end else face.turned(), Paint.BLACK, Transform3D(Basis(side, side.cross(ring.d), ring.d), ring.c))
	Made.mesh(self, m.mesh())


# Its cross-section at a radius, as [side, up] from the axis: from the left lip under to the right one, or back.
static func _arc(r: float, way: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in _STEPS + 1:
		var a := lerpf(-_REACH, _REACH, float(k) / _STEPS) * way
		out.push_back(Vector2(sin(a), -cos(a)) * r)
	return out
