@tool
class_name Seesaw
extends AnimatableBody3D
# A board on an axle between two posts, its weight on the axle, so it stays put until something rolls onto it.

enum Dips { BOTH_ENDS, NEAR_END, FAR_END }

const _THICKNESS := 0.1
const _POST := Vector3(0.22, 0.24, 1.2)
# How wide a post is at its top, along the board.
const _POST_TOP := 0.4
const _STUB_R := 0.09
const _STUB_LONG := _POST.x + 0.2
const _STUB_IN := 0.03

## Width (x) and length (z) of the board.
@export var size := Vector2(4, 8):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)
## How high the axle is.
@export_range(0.2, 10, 0.1, "or_greater") var height := 1.2:
	set(v):
		height = v
		Made.again(self)
## Degrees its near end (+z) starts down.
@export_range(-60, 60, 1, "suffix:°") var tilt := 10.0:
	set(v):
		tilt = v
		Made.again(self)
## Which of its ends can go down.
@export var dips := Dips.BOTH_ENDS:
	set(v):
		dips = v
		Made.again(self)
## Stays put, however it leans, until something touches the board.
@export var waits := false

@onready var board: RigidBody3D = $Board
@onready var _joint: HingeJoint3D = $Hinge


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	if waits:
		board.freeze = true
		board.body_entered.connect(func(_b: Node) -> void: _let_go.call_deferred())
	else:
		board.top_level = true
	_joint.node_a = ^".."
	_joint.node_b = ^"../Board"


func _let_go() -> void:
	board.top_level = true
	board.freeze = false


# The angles it can turn through: down to where an end meets the surface.
func _range() -> Vector2:
	var reach := Vector2(size.y, _THICKNESS).length() / 2
	var most := (asin(height / reach) if height < reach else PI / 2) - atan2(_THICKNESS, size.y)
	return Vector2(0.0 if dips == Dips.NEAR_END else -most, 0.0 if dips == Dips.FAR_END else most)


func _build() -> void:
	Made.clear(self)
	Made.clear(board)
	var turns := _range()
	var axle := Vector3(0, height, 0)
	Made.mesh(self, Model.shared("seesaw posts %s %s" % [size.x, height], _draw_posts))
	for side: float in [1.0, -1.0]:
		Made.shape(self, Made.hull(_post(side)))
		Made.shape(self, Made.cylinder(_STUB_R, _STUB_LONG), Transform3D(Surf.ALONG_X, axle + _stub(side)))
	board.top_level = false
	board.transform = Transform3D(Basis(Vector3.RIGHT, clampf(deg_to_rad(tilt), turns.x, turns.y)), axle)
	var solid := Vector3(size.x, _THICKNESS, size.y)
	Made.mesh(board, Model.shared("seesaw %s" % size, Machined.slats.bind(Vector3(size.x, size.y, _THICKNESS), Basis(Vector3.RIGHT, PI / 2))))
	Made.shape(board, Made.box(solid, _THICKNESS / 2 - 0.01))
	_joint.position = axle
	_joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT, dips != Dips.BOTH_ENDS)
	# A hinge counts its angles the other way round.
	_joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -turns.y)
	_joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, -turns.x)


# A post from the side, z as x: a tall wedge standing on its wide end.
func _post_outline() -> PackedVector2Array:
	var h := height + _POST.y
	return PackedVector2Array([Vector2(_POST.z / 2, 0), Vector2(_POST_TOP / 2, h), Vector2(-_POST_TOP / 2, h), Vector2(-_POST.z / 2, 0)])


func _post_x(side: float) -> float:
	return side * (size.x / 2 + _POST.x / 2 + 0.05)


func _post(side: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for v in _post_outline():
		for x: float in [-1.0, 1.0]:
			out.push_back(Vector3(_post_x(side) + x * _POST.x / 2, v.y, v.x))
	return out


func _stub(side: float) -> Vector3:
	return Vector3(side * (size.x / 2 + _STUB_LONG / 2 - _STUB_IN), 0, 0)


# A pair of thin wedges at each side for the axle to turn in. The board is thinner than the axle, so the axle shows only as a
# stub from each into the board's edge.
func _draw_posts(m: Model) -> void:
	for side: float in [1.0, -1.0]:
		for x: float in [-1.0, 1.0]:
			m.add(Machined.blade(_post_outline(), Machined.BAR), Paint.BLACK if x == side else Paint.WHITE, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(_post_x(side) + x * (_POST.x - Machined.BAR) / 2, 0, 0)))
		m.add(Surf.cylinder(_STUB_R, _STUB_LONG, 24), Paint.WHITE, Transform3D(Surf.ALONG_X, Vector3(0, height, 0) + _stub(side)))
		m.add(Surf.band(_STUB_R + 0.05, _STUB_R + 0.02, _POST.x + 0.02, 32), Paint.LIGHT, Transform3D(Surf.ALONG_X, Vector3(_post_x(side), height, 0)))
