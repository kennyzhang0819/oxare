@tool
@abstract
class_name Platform
extends Node3D
# A piece the ball rolls on. Its origin is on its top surface. Level and at rest, it is welded into the level's one floor
# (FloorMesh); leaning or carried by something, it is a body of its own.

const THICKNESS := 1.0
# The rounded edge all round: how far in it starts, and how far it drops.
const LIP := 0.16
const LIP_DROP := 0.12
# The steel frame round the deck, edge and all.
const FRAME := 0.42

# Its own body, when it has one: the ball can cling to the face it turns up.
var body: AnimatableBody3D


func _ready() -> void:
	_build()


# Whether the level's floor carries the ball over it.
func is_welded() -> bool:
	return is_level() and not Mover.carries(self)


func is_level() -> bool:
	return basis.y.is_equal_approx(Vector3.UP)


# Its look, and its body if it is not part of the level's floor.
func _build() -> void:
	Made.clear(self)
	var made := _shaped().build()
	_wear(made)
	body = null
	if not is_welded():
		body = Made.child(self, AnimatableBody3D.new())
		body.sync_to_physics = false
		body.collision_layer = Layers.SOLID
		body.collision_mask = 0
		_solidify(made)


func _wear(made: PlatformMesh) -> void:
	Made.mesh(self, made.mesh())


func _solidify(_made: PlatformMesh) -> void:
	var own := FloorMesh.new()
	own.add(self)
	own.weld().shape_into(body)


# The platform's drawn shape, set up but not built.
@abstract func _shaped() -> PlatformMesh


# Hands its top to a floor, in patches (FloorMesh.lay).
@abstract func _lay(on: FloorMesh) -> void


static func flat_loop(pts: PackedVector2Array, y := 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	for v in pts:
		out.push_back(Vector3(v.x, y, v.y))
	return out
