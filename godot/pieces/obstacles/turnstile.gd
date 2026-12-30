@tool
class_name Turnstile
extends AnimatableBody3D
# Gates of flat steel bars round a post that swing freely about it: the ball shoves its way through. Its origin is on
# the surface.

const _POST := 0.24
const _THICK := 0.14
const _CLEAR := 0.05

## From the post's middle to the panels' ends.
@export_range(1, 8, 0.5, "or_greater") var reach := 2.5:
	set(v):
		reach = v
		Made.again(self)
@export_range(0.6, 5, 0.1, "or_greater") var height := 1.3:
	set(v):
		height = v
		Made.again(self)
@export_range(2, 6) var panels := 4:
	set(v):
		panels = maxi(v, 1)
		Made.again(self)

@onready var wheel: RigidBody3D = $Wheel
@onready var _joint: HingeJoint3D = $Hinge


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	wheel.top_level = true
	# Standing on something still, everything but its turning is locked outright, which no push can bend.
	var still := not Mover.carries(self)
	for lock: StringName in [&"axis_lock_linear_x", &"axis_lock_linear_y", &"axis_lock_linear_z", &"axis_lock_angular_x", &"axis_lock_angular_z"]:
		wheel.set(lock, still)
	_joint.node_a = ^".."
	_joint.node_b = ^"../Wheel"


func _build() -> void:
	Made.clear(self)
	Made.clear(wheel)
	wheel.top_level = false
	wheel.transform = Transform3D.IDENTITY
	Made.mesh(self, Model.shared("turnstile post %s" % height, func(m: Model) -> void:
		m.add(Surf.drum(_POST * 0.6, 0, height + 0.12, 0.03), Paint.BLACK)
		m.add(Surf.drum(_POST + 0.02, height + 0.12, height + 0.2, 0.025), Paint.WHITE)))
	Made.shape(self, Made.cylinder(_POST, height + 0.2), Transform3D(Basis.IDENTITY, Vector3(0, height / 2 + 0.1, 0)))
	Made.mesh(wheel, Model.shared("turnstile %s %s %s" % [reach, height, panels], _draw))
	for k in panels:
		Made.shape(wheel, Made.box(_panel(), 0.03), _place(k))


func _panel() -> Vector3:
	return Vector3(reach - _POST - 0.04, height - _CLEAR, _THICK)


func _place(k: int) -> Transform3D:
	var b := Basis(Vector3.UP, k * TAU / panels)
	return Transform3D(b, b * Vector3((reach + _POST + 0.04) / 2, 0, 0) + Vector3(0, (height + _CLEAR) / 2, 0))


func _draw(m: Model) -> void:
	var size := _panel()
	var post := 0.12
	var n := maxi(2, roundi(size.y / 0.42))
	var gap := 0.14
	var tall := (size.y + gap) / n - gap
	for k in panels:
		m.frame = _place(k)
		for i in n:
			m.put(Surf.rounded_box(Vector3(size.x, tall, 0.06), 0.02, 1), Paint.WHITE, Vector3(-post / 2, (tall - size.y) / 2 + i * (tall + gap), 0))
		m.put(Surf.rounded_box(Vector3(post, size.y, _THICK), 0.025, 1), Paint.WHITE, Vector3((size.x - post) / 2, 0, 0))
	m.frame = Transform3D.IDENTITY
	for i in n:
		m.add(Surf.drum(_POST + 0.04, _CLEAR + i * (tall + gap), _CLEAR + i * (tall + gap) + tall, 0.025), Paint.IRON)
	m.add(Surf.cylinder(_POST * 0.6 + 0.012, height - _CLEAR, 24), Paint.LIGHT, Transform3D(Basis.IDENTITY, Vector3(0, (height + _CLEAR) / 2, 0)))
