@tool
class_name Cell
extends Prop
# A heavy cage with light in it, for the ball to push onto a Plate and leave there.

const SIZE := 1.1


func _build() -> void:
	Made.clear(self)
	var at := Transform3D(Basis.IDENTITY, Vector3(0, SIZE / 2, 0))
	Made.mesh(self, Model.shared("cell", Machined.lantern.bind(Vector3.ONE * SIZE)), at)
	Made.shape(self, Made.box(Vector3.ONE * SIZE, rounding(Vector3.ONE * SIZE)), at)


# Drawn to rest over `at`, each step it is on a Plate; the ball can still push it off.
func settle(at: Vector3) -> void:
	var off := at - global_position
	apply_central_force((Vector3(off.x, 0, off.z) * 14 - Vector3(linear_velocity.x, 0, linear_velocity.z) * 6) * mass)
