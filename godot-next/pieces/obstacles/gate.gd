@tool
class_name Gate
extends AnimatableBody3D
# Two white arches over a lane with a rail between them, and a heavy cube hung from the rail on a chain. Its origin is on
# the platform's surface, midway between the arches; the lane runs along z.

const _CORNER := 0.6
const _ROUND := 0.07
const _GAP := 0.5
const _BEND := 0.3
const _LINK_R := 0.19
const _LINK_T := 0.06
const _LINK_LONG := 0.16
const _CHAIN_R := _LINK_R + _LINK_T
const _CUBE_LIFT := 0.25
const _LINK := preload("res://pieces/obstacles/gate_link.tscn")
const _CUBE := preload("res://pieces/obstacles/gate_cube.tscn")

## Across the lane, and from one arch to the other.
@export var size := Vector2(8, 6):
	set(v):
		size = v.max(Vector2(1, 1.5))
		Made.again(self)
@export_range(2.5, 20, 0.5, "or_greater") var height := 5.0:
	set(v):
		height = v
		Made.again(self)

# The hanging parts, top link first and the cube last.
var chain: Array[RigidBody3D] = []


func _ready() -> void:
	_build()


# Heights of the rail's axis and the hanging cube's middle.
func _rail_y() -> float:
	return height - PillarParts.DEPTH / 2


func _cube_y() -> float:
	return _CUBE_LIFT + Cube.SIZE / 2


# The links' heights, top first.
func _link_ys() -> PackedFloat64Array:
	var outer := _LINK_LONG + _LINK_R + _LINK_T
	var top := _rail_y() + Rails.RADIUS - (outer - 2 * _LINK_T)
	var bottom := _cube_y() + Cube.SIZE / 2 + outer
	var n := maxi(2, roundi((top - bottom) / (2 * (_LINK_LONG + _LINK_R - _LINK_T))) + 1)
	var out := PackedFloat64Array()
	for k in n:
		out.push_back(lerpf(top, bottom, float(k) / (n - 1)))
	return out


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("gate %s %s" % [size, height], _draw))
	var z := PillarParts.WIDTH / 2 - _ROUND
	var strip := _strip(_ROUND)
	var foot := -Platform.THICKNESS / 2 + PillarParts.DEPTH / 2 + _BEND
	var ears := PillarParts.ear_hulls(foot, _leg_top())
	for at: float in [size.y / 2, -size.y / 2]:
		for k in strip[0].size() - 1:
			var pts := PackedVector3Array()
			for q: Vector2 in [strip[0][k], strip[1][k], strip[0][k + 1], strip[1][k + 1]]:
				pts.push_back(Vector3(q.x, q.y, at + z))
				pts.push_back(Vector3(q.x, q.y, at - z))
			Made.shape(self, Made.hull(Geo.rounded_cloud(pts, _ROUND)))
		for leg: float in [1.0, -1.0]:
			for ear in ears:
				Made.shape(self, ear, _leg(leg, at))
	Made.shape(self, Made.capsule(Rails.RADIUS, size.y + 2 * Rails.RADIUS), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, _rail_y(), 0)))
	_hang()


# Where a leg's own pillar frame stands.
func _leg(side: float, z: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(side * (size.x / 2 + _GAP + PillarParts.DEPTH / 2), 0, z))


# Each part hangs from the one above by a joint that bends any way but never twists, so the links stay crossed. The top
# one's also slides along the rail, stopped a link's width short of each arch.
func _hang() -> void:
	chain.clear()
	var ys := _link_ys()
	var joints := PackedFloat64Array([_rail_y()])
	for k in ys.size():
		var link: RigidBody3D = _LINK.instantiate()
		link.position.y = ys[k]
		Made.child(self, link)
		Made.mesh(link, Model.shared("gate link", _draw_link), Transform3D(Basis(Vector3.UP, (k % 2) * PI / 2)))
		Made.shape(link, Made.capsule(_CHAIN_R, 2 * (_LINK_LONG + _CHAIN_R)))
		chain.append(link)
		joints.push_back((ys[k] + ys[k + 1]) / 2 if k < ys.size() - 1 else _cube_y() + Cube.SIZE / 2)
	var cube: RigidBody3D = _CUBE.instantiate()
	cube.position.y = _cube_y()
	Made.child(self, cube)
	Cube.dress(cube)
	chain.append(cube)
	if Engine.is_editor_hint():
		return
	for part in chain:
		part.top_level = true
	for k in chain.size():
		var j := Generic6DOFJoint3D.new()
		# x runs up the chain, so the turn held is the twist; z runs along the rail.
		j.transform = Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(0, joints[k], 0))
		j.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		j.set_flag_z(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, false)
		if k == 0:
			var reach := size.y / 2 - PillarParts.WIDTH / 2 - _CHAIN_R
			j.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -reach)
			j.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, reach)
		Made.child(self, j)
		j.node_a = j.get_path_to(self if k == 0 else chain[k - 1])
		j.node_b = j.get_path_to(chain[k])


# An arch as cross-sections from the right leg's foot over the beam to the left one's: two parallel lists, outer and
# inner, `inset` in from both edges.
func _strip(inset: float) -> Array[PackedVector2Array]:
	var d := PillarParts.DEPTH
	var xi := size.x / 2 + _GAP
	var y0 := -Platform.THICKNESS / 2 - d / 2
	var outer := PackedVector2Array([Vector2(size.x / 2 - 0.05, y0 + inset)])
	var inner := PackedVector2Array([Vector2(size.x / 2 - 0.05, y0 + d - inset)])
	for q: Array in [[Vector2(xi - _BEND, y0 + d + _BEND), _BEND, -PI / 2, 8], [Vector2(xi - _CORNER, height - d - _CORNER), _CORNER, 0.0, 10]]:
		for k: int in q[3] + 1:
			var u := Vector2.from_angle(q[2] + (PI / 2) * k / q[3])
			outer.push_back(q[0] + u * (q[1] + d - inset))
			inner.push_back(q[0] + u * (q[1] + inset))
	for i in range(outer.size() - 1, -1, -1):
		outer.push_back(outer[i] * Vector2(-1, 1))
		inner.push_back(inner[i] * Vector2(-1, 1))
	return [outer, inner]


func _leg_top() -> float:
	return height - PillarParts.DEPTH - _CORNER + 0.4


func _draw(m: Model) -> void:
	var w := PillarParts.WIDTH
	var d := PillarParts.DEPTH
	var strip := _strip(_ROUND)
	var outline := strip[0].duplicate()
	for i in range(strip[1].size() - 1, -1, -1):
		outline.push_back(strip[1][i])
	var arch := Surf.bar(outline, w - 2 * _ROUND, _ROUND)
	var cx := size.x / 2 + _GAP - _CORNER
	var gap := 0.25
	var n := maxi(1, roundi(cx))
	var pw := (2 * cx - gap * (n + 1)) / n
	for z: float in [size.y / 2, -size.y / 2]:
		m.frame = Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
		m.add(arch, Paint.WHITE)
		for yaw: float in [0.0, PI]:
			var b := Basis(Vector3.UP, yaw)
			for k in n:
				m.add(Surf.rect(pw, d * 0.6), Paint.BOARD_WIDE, Transform3D(b, b * Vector3(-cx + gap + pw / 2 + k * (pw + gap), 0, w / 2 + Paint.OFF) + Vector3(0, height - d / 2, 0)))
		for side: float in [1.0, -1.0]:
			m.frame = _leg(side, z)
			PillarParts.draw_trim(m, -Platform.THICKNESS / 2 + d / 2 + _BEND, _leg_top())
	m.frame = Transform3D.IDENTITY
	m.add(Surf.cylinder(Rails.RADIUS, size.y, 24), Paint.WHITE, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, _rail_y(), 0)))


static func _draw_link(m: Model) -> void:
	var rings: Array[Geo.Ring] = []
	for k in 65:
		var a := TAU * k / 64
		# A "0" in the x-y plane, long along y.
		var d := Vector3(-sin(a), cos(a), 0)
		rings.append(Geo.Ring.new(Vector3(_LINK_R * cos(a), _LINK_R * sin(a) + _LINK_LONG * (1 if k <= 32 else -1), 0), d))
		if k == 32 or k == 64:
			rings.append(Geo.Ring.new(Vector3(_LINK_R * cos(a), -rings[-1].c.y, 0), d))
	m.add(Surf.smooth(Geo.sweep_tube(rings, _LINK_T, false, 10)), Paint.WHITE)
