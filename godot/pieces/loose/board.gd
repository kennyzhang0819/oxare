@tool
class_name Board
extends RigidBody3D
# A loose board that only slides straight up and down, and turns about the level line square to its length: leant on
# something it tips over the edge of it. Its origin is its middle.

## Width (x) and length (z).
@export var size := Vector2(4, 8):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)
## Stays put, however it leans, until something touches it.
@export var waits := false

@onready var _track: Generic6DOFJoint3D = $Track


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	var along := global_basis.z if Vector2(global_basis.z.x, global_basis.z.z).length() > 1e-3 else global_basis.x
	var line := Vector3(along.z, 0, -along.x).normalized()
	_track.global_basis = Basis(line, Vector3.UP, line.cross(Vector3.UP))
	_track.node_a = ^".."
	if waits:
		freeze = true
		body_entered.connect(func(_b: Node) -> void: set_deferred(&"freeze", false))


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("board %s" % size, func(m: Model) -> void: Plank.board(m, Vector3(size.x, size.y, Plank.THICKNESS), 0.1, Basis(Vector3.RIGHT, PI / 2))))
	Made.shape(self, Made.box(Vector3(size.x, Plank.THICKNESS, size.y), Plank.THICKNESS / 2 - 0.01))
