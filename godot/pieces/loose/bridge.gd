@tool
class_name Bridge
extends AnimatableBody3D
# A hanging bridge: planks chained by hinges across a gap, sagging a little at rest. Its origin is midway between the two
# edges it hangs from, at their surface.

const _PITCH := 1.0
const _THICKNESS := 0.16
const _GAP := 0.14
const _DROP := Platform.LIP_DROP + _THICKNESS / 2
const _SLACK := 0.025
const _BARREL_R := 0.06
const _BARREL_IN := 0.25
const _LUG := Vector3(0.22, 0.26, 0.4)
const _LUG_AT := Vector2(0.45, 0.12)
const _LUG_ROUND := 0.04
const _PLANK := preload("res://pieces/loose/bridge_plank.tscn")

## Width (x) of the planks, and the gap (z) they cross.
@export var size := Vector2(4, 8):
	set(v):
		size = v.max(Vector2(1, 2 * _PITCH))
		Made.again(self)

# From the near end (+z) to the far one.
var planks: Array[RigidBody3D] = []


func _ready() -> void:
	_build()


# The hinges at rest from the near anchor to the far one, on an arc through both so every link is exactly as long.
func _hinges() -> PackedVector3Array:
	var n := maxi(1, roundi(size.y / _PITCH))
	var link := size.y * (1 + _SLACK) / n
	# Half the angle a link takes up at the arc's centre: sin(n b) / sin(b) = gap / link.
	var lo := 1e-6
	var hi := PI / (2 * n)
	for i in 60:
		var m := (lo + hi) / 2
		if sin(n * m) / sin(m) > size.y / link:
			lo = m
		else:
			hi = m
	var b := (lo + hi) / 2
	var r := link / (2 * sin(b))
	var out := PackedVector3Array()
	for k in n + 1:
		var a := (n - 2 * k) * b
		out.push_back(Vector3(0, -_DROP - r * (cos(a) - cos(n * b)), r * sin(a)))
	return out


func _build() -> void:
	Made.clear(self)
	planks.clear()
	var hinges := _hinges()
	var link := hinges[0].distance_to(hinges[1])
	Made.mesh(self, Model.shared("bridge ends %s" % size, _draw_ends.bind(hinges)))
	for i in 2:
		for x: float in [1.0, -1.0]:
			Made.shape(self, Made.box(_LUG, _LUG_ROUND), Transform3D(Basis.IDENTITY, _lug(hinges[-i], i, x)))
	Made.shape(self, _barrel(), Transform3D(Surf.ALONG_X, hinges[-1]))
	var plank := Vector3(size.x, _THICKNESS, link - _GAP)
	for k in hinges.size() - 1:
		var way := hinges[k] - hinges[k + 1]
		var p: RigidBody3D = _PLANK.instantiate()
		p.transform = Transform3D(Basis(Vector3.RIGHT, -atan2(way.y, way.z)), (hinges[k] + hinges[k + 1]) / 2)
		Made.child(self, p)
		Made.mesh(p, Model.shared("bridge plank %s" % plank, _draw_plank.bind(plank, link)))
		Made.shape(p, Made.box(plank, 0.04))
		# The barrel across its near end, so there is one in every gap.
		Made.shape(p, _barrel(), Transform3D(Surf.ALONG_X, Vector3(0, 0, link / 2)))
		planks.append(p)
	if Engine.is_editor_hint():
		return
	for p in planks:
		p.top_level = true
	for k in hinges.size():
		var j := HingeJoint3D.new()
		j.transform = Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), hinges[k])
		Made.child(self, j)
		j.node_a = j.get_path_to(planks[k - 1] if k > 0 else self)
		j.node_b = j.get_path_to(planks[k] if k < planks.size() else self)


func _barrel() -> CylinderShape3D:
	return Made.cylinder(_BARREL_R, size.x - 2 * _BARREL_IN)


# A lug at the near end (0) or the far one (1), on the `x` side.
func _lug(hinge: Vector3, end: int, x: float) -> Vector3:
	return hinge + Vector3(x * (size.x / 2 - _LUG_AT.x), 0, _LUG_AT.y if end == 0 else -_LUG_AT.y)


func _draw_ends(m: Model, hinges: PackedVector3Array) -> void:
	m.add(Surf.cylinder(_BARREL_R, size.x - 2 * _BARREL_IN, 24), Paint.BLACK, Transform3D(Surf.ALONG_X, hinges[-1]))
	for i in 2:
		for x: float in [1.0, -1.0]:
			m.put(Surf.rounded_box(_LUG, _LUG_ROUND, 2), Paint.BLACK, _lug(hinges[-i], i, x))


# Thin slats on a pair of black cables.
func _draw_plank(m: Model, plank: Vector3, link: float) -> void:
	var gap := 0.08
	var n := Machined.steps(plank.z)
	var slat := Vector3(plank.x, plank.y * 0.6, (plank.z + gap) / n - gap)
	for k in n:
		m.put(Surf.rounded_box(slat, 0.025, 1), Paint.WHITE, Vector3(0, plank.y * 0.2, (k + 0.5) * (slat.z + gap) - (plank.z + gap) / 2))
	for x: float in [-1.0, 1.0]:
		m.add(Surf.cylinder(0.05, link, 12), Paint.BLACK, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x * (plank.x / 2 - _LUG_AT.x), -0.02, 0)))
	m.add(Surf.cylinder(_BARREL_R, size.x - 2 * _BARREL_IN, 24), Paint.BLACK, Transform3D(Surf.ALONG_X, Vector3(0, 0, link / 2)))
