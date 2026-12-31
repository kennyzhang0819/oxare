@tool
class_name Rig
extends Machine
# Moves whatever is put under it as a child: lifted, shifted or turned as far as it has light, and back again without. A
# Winch turns it as far as it is itself turned.

## How far it moves them with all of its light.
@export var shift := Vector3(0, 4, 0)
## Degrees it turns them about its own upright, anticlockwise from above.
@export_range(-360, 360, 1, "suffix:°") var turn := 0.0
## Seconds it takes at least.
@export_range(0.1, 20, 0.1, "or_greater", "suffix:s") var seconds := 2.0

# Where each child stands without light.
var _homes := {}
var _at := 0.0


func _ready() -> void:
	set_physics_process(not Engine.is_editor_hint())
	if Engine.is_editor_hint():
		child_order_changed.connect(update_configuration_warnings)
		return
	for n in get_children():
		if n is Node3D:
			_homes[n] = n.transform


func _physics_process(delta: float) -> void:
	var was := _at
	_at = _toward(_at, seconds, delta)
	if _at != was:
		var pose := posed(smoothstep(0, 1, _at) if seconds > 0.5 else _at)
		for n: Node3D in _homes:
			n.transform = pose * _homes[n]


func posed(share: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn) * share), shift * share)


# Everywhere it moves things, as shifts in the world from where they stand; turning keeps them about where they are.
func reach() -> AABB:
	return AABB().expand(global_basis * shift)


func _get_configuration_warnings() -> PackedStringArray:
	return ["It moves its children: put a Slab, and whatever rides on it, under it."] if get_child_count() == 0 else []
