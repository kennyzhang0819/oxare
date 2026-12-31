@tool
@abstract
class_name Prop
extends RigidBody3D
# A loose thing the ball can shove about. Fallen off the level, it goes back to where it started. Its origin is on what it
# stands on. Props never sleep: one that did would hang in the air when what it rests on moves away.

const FEEL: Feel = preload("res://ball/feel.tres")

# Where it was on the first step, which is after a Mover it starts on has taken its own place.
var _home: Variant
var _going_home := false


func _ready() -> void:
	_build()
	# Set in the editor it would be saved into the level.
	if not Engine.is_editor_hint():
		linear_damp = FEEL.prop_damping
		angular_damp = FEEL.prop_damping


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _home == null:
		_home = state.transform
	if _going_home:
		_going_home = false
		state.transform = _home
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		reset_physics_interpolation.call_deferred()


# The level calls it when it falls out of the bottom.
func fell_out() -> void:
	_going_home = true


@abstract func _build() -> void


# Corner rounding of a small box of this size.
static func rounding(size: Vector3) -> float:
	return minf(0.08, minf(size.x, minf(size.y, size.z)) / 2) * 0.99
