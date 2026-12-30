@tool
class_name Rails
extends PathPiece
# A pair of rails for the ball to roll along between, or a single one to balance on. Its curve is the line between them.
# Black ties hang under them, and from those a line of light.

enum End { OPEN, JOINED, STANDING }

const RADIUS := 0.11
const GAUGE := 0.92
const _SIDES := 24
const _STAND := 0.55
const _FOOT_BEND := 0.2
const _TIES := 1.6
const _HANG := 0.36

@export_enum("One:1", "Two:2") var rails := 2:
	set(v):
		rails = v
		Made.again(self)
## What the rails do where the curve starts: stop short (to run into a wall), join up round the end, or turn down to stand
## on the surface below.
@export var start := End.OPEN:
	set(v):
		start = v
		Made.again(self)
## What the rails do where the curve ends.
@export var finish := End.OPEN:
	set(v):
		finish = v
		Made.again(self)


# How high the rails' line is over what the ball's underside follows on them.
static func ride_height(of: int) -> float:
	return -RADIUS if of == 1 else Ball.RADIUS - sqrt(pow(Ball.RADIUS + RADIUS, 2) - pow(GAUGE / 2, 2))


# Where the ball touches a rail, in radians from straight up.
func _touch() -> float:
	return 0.0 if rails == 1 else atan2(GAUGE / 2, Ball.RADIUS - ride_height(2))


func _make() -> void:
	var line := with_feet(curve, start == End.STANDING, finish == End.STANDING, _STAND, _FOOT_BEND)
	var rings := PathRings.along(line, corner_radius)
	if rings.size() < 2:
		return
	var m := Model.new()
	for rail: Array in _lines(rings):
		var along: Array[Geo.Ring] = rail[0]
		var off: float = rail[1]
		# A flat facet turned to where the ball touches it, so it rolls as on a true circle.
		Made.shape(body, Made.surface(Geo.rail_sweep(along, off, RADIUS, _SIDES, _touch())))
		m.add(Surf.smooth(Geo.rail_sweep(along, off, RADIUS, 16, 0)), Paint.WHITE)
	_draw_under(m)
	if rails == 1:
		for cap: Array in [[start, rings[0].c], [finish, rings[-1].c]]:
			if cap[0] == End.JOINED:
				var ball := SphereShape3D.new()
				ball.radius = RADIUS
				Made.shape(body, ball, Transform3D(Basis.IDENTITY, cap[1]))
				m.put(Surf.ball(RADIUS, 16, 8), Paint.WHITE, cap[1])
	Made.mesh(self, m.mesh())


# The ties, half hoops from rail to rail or pins under a single one, and the light along their lowest points.
func _draw_under(m: Model) -> void:
	var clear := func(end: End) -> float: return _STAND if end == End.STANDING else 0.0
	var way := trimmed(PathRings.along(curve, corner_radius), clear.call(start), clear.call(finish))
	if way.size() < 2:
		return
	var ties := spots(way, _TIES, 0.2)
	var side := Geo.rail_sides(ties)
	for i in ties.size():
		var q := ties[i]
		var at := Transform3D(Basis(side[i], side[i].cross(q.d), -q.d), q.c)
		if rails == 1:
			m.add(Machined.rod_between(Vector3.ZERO, Vector3(0, -_HANG, 0), 0.03), Paint.BLACK, at)
			continue
		var bow: Array[Geo.Ring] = []
		for k in 13:
			var a := PI * k / 12
			bow.append(Geo.Ring.new(Vector3(-cos(a) * GAUGE / 2, -sin(a) * _HANG, 0), Vector3(sin(a) * GAUGE / 2, -cos(a) * _HANG, 0).normalized()))
		m.add(Surf.smooth(Geo.sweep_tube(bow, 0.035, false, 8)), Paint.BLACK, at)
	m.add(Surf.smooth(Geo.sweep_tube(beside(way, 0, -_HANG), 0.02, false, 6)), Paint.LIGHT)


# Each rail as the rings it follows and how far to their side it runs.
func _lines(rings: Array[Geo.Ring]) -> Array[Array]:
	if rails == 1:
		return [[rings, 0.0]]
	if start == End.JOINED or finish == End.JOINED:
		return [[Geo.rails_loop(rings, GAUGE / 2, start == End.JOINED, finish == End.JOINED), 0.0]]
	return [[rings, -GAUGE / 2], [rings, GAUGE / 2]]
