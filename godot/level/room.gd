@tool
class_name Room
extends Level
# A puzzle on foot: a level on an endless plane at height 0, at dusk, with nothing to fall off. Its way out is a Halo.

const _DUSK := preload("res://styles/dusk.tres")
const _GRAVITY := 24.0

## The hero can leave an echo here.
@export var echoes := false


func look() -> Style:
	return _DUSK


func start_place() -> Transform3D:
	return _start.global_transform.orthonormalized() if _start else Transform3D.IDENTITY


func _gravity() -> void:
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, _GRAVITY)


# The plane, instead of platforms.
func _weld() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.collision_layer = Layers.FLOOR
	ground.collision_mask = 0
	Made.shape(ground, WorldBoundaryShape3D.new())
	Made.child(self, ground)


func _add_bottom() -> void:
	pass
