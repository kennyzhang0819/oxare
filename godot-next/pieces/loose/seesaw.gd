@tool
class_name Seesaw
extends AnimatableBody3D
# A board on an axle between two posts, its weight on the axle, so it stays put until something rolls onto it.

enum Dips { BOTH_ENDS, NEAR_END, FAR_END }

const _THICKNESS := 0.1
const _POST := Vector3(0.36, 0.3, 0.8)
const _POST_ROUND := 0.16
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
		var post := _post(side)
		Made.shape(self, Made.box(post.size, _POST_ROUND), Transform3D(Basis.IDENTITY, post.get_center()))
		Made.shape(self, Made.cylinder(_STUB_R, _STUB_LONG), Transform3D(Surf.ALONG_X, axle + _stub(side)))
	board.top_level = false
	board.transform = Transform3D(Basis(Vector3.RIGHT, clampf(deg_to_rad(tilt), turns.x, turns.y)), axle)
	var solid := Vector3(size.x, _THICKNESS, size.y)
	Made.mesh(board, Model.shared("seesaw %s" % size, func(m: Model) -> void: Plank.board(m, Vector3(size.x, size.y, _THICKNESS), 0.1, Basis(Vector3.RIGHT, PI / 2))))
	Made.shape(board, Made.box(solid, _THICKNESS / 2 - 0.01))
	_joint.position = axle
	_joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT, dips != Dips.BOTH_ENDS)
	# A hinge counts its angles the other way round.
	_joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -turns.y)
	_joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, -turns.x)


func _post(side: float) -> AABB:
	var box := Vector3(_POST.x, height + _POST.y, _POST.z)
	return AABB(Vector3(side * (size.x / 2 + box.x / 2 + 0.05), box.y / 2, 0) - box / 2, box)


func _stub(side: float) -> Vector3:
	return Vector3(side * (size.x / 2 + _STUB_LONG / 2 - _STUB_IN), 0, 0)


# Rounded white posts with a dark slotted face and a lit cap. The board is thinner than the axle, so the axle shows only
# as a stub from each post into the board's edge.
func _draw_posts(m: Model) -> void:
	for side: float in [1.0, -1.0]:
		m.add(Surf.cylinder(_STUB_R, _STUB_LONG, 24), Paint.METAL, Transform3D(Surf.ALONG_X, Vector3(0, height, 0) + _stub(side)))
		var post := _post(side)
		var at := post.get_center()
		m.put(Surf.rounded_box(post.size, _POST_ROUND), Paint.WHITE, at)
		var b := Basis(Vector3.UP, side * PI / 2)
		var face := func(z: float, off: float) -> Transform3D: return Transform3D(b, at + Vector3(side * (post.size.x / 2 + off), -0.05, z))
		m.add(Surf.rect(post.size.z * 0.5, post.size.y - 0.6), Paint.METAL, face.call(0.0, Paint.OFF / 2))
		for z: float in [-0.08, 0.08]:
			m.add(Surf.rect(0.06, post.size.y - 0.8), Paint.SLATE, face.call(z, Paint.OFF))
		m.add(Surf.rect(post.size.x - 2 * _POST_ROUND, post.size.z - 2 * _POST_ROUND), Paint.GLOW_CYAN, Transform3D(Surf.FLAT, at + Vector3(0, post.size.y / 2 + Paint.OFF, 0)))
