@tool
class_name Cell
extends Prop
# A heavy cage with light in it, for the ball to push onto a Plate and leave there. Once it has come to rest on something
# lower than it began, that is where it comes back to when it falls: the ball may not get back up.

const SIZE := 1.1
# How slow is at rest, and for how many seconds.
const _SLOW := 0.2
const _REST := 0.25

var _still := 0.0


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	super(state)
	_still = _still + state.step if state.linear_velocity.length() < _SLOW else 0.0
	if _still > _REST and state.transform.origin.y < _home.origin.y - 1:
		_home = state.transform


func _build() -> void:
	Made.clear(self)
	var at := Transform3D(Basis.IDENTITY, Vector3(0, SIZE / 2, 0))
	Made.mesh(self, Model.shared("cell", Machined.lantern.bind(Vector3.ONE * SIZE)), at)
	Made.shape(self, Made.box(Vector3.ONE * SIZE, rounding(Vector3.ONE * SIZE)), at)


# Drawn to rest over `at`, each step it is on a Plate; the ball can still push it off.
func settle(at: Vector3) -> void:
	var off := at - global_position
	apply_central_force((Vector3(off.x, 0, off.z) * 14 - Vector3(linear_velocity.x, 0, linear_velocity.z) * 6) * mass)
