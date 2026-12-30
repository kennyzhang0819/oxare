@tool
class_name Hole
extends Node3D
# A rectangular hole through the Slab it is a child of. Only the editor draws it.

## Width (x) and length (z), in units.
@export var size := Vector2(4, 4):
	set(v):
		size = v.max(Vector2(0.5, 0.5))
		Made.again(self)


func _ready() -> void:
	set_notify_local_transform(Engine.is_editor_hint())
	_build()


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		_recut()
	elif what == NOTIFICATION_UNPARENTED and Engine.is_editor_hint():
		_recut.call_deferred()


# Its outline on the slab.
func outline() -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in Poly.rect(size.x, size.y):
		var q := transform * Vector3(v.x, 0, v.y)
		out.push_back(Vector2(q.x, q.z))
	return out


func _build() -> void:
	Made.clear(self)
	if Engine.is_editor_hint():
		var mark := PlaneMesh.new()
		mark.size = size
		mark.material = preload("res://art/materials/hole_mark.tres")
		Made.mesh(self, mark, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), false)
	_recut()


func _recut() -> void:
	if get_parent() is Slab:
		Made.again(get_parent())


func _get_configuration_warnings() -> PackedStringArray:
	return [] if get_parent() is Slab else ["A Hole cuts the Slab it is a child of. Drag it onto one in the Scene dock."]
