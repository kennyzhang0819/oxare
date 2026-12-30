@tool
class_name Cube
extends Prop
# A Crate as big as the ball.

const SIZE := 1.0


func _build() -> void:
	Made.clear(self)
	dress(self, Vector3(0, SIZE / 2, 0))


# Its look and shape, its middle at `at`: a Gate hangs one too.
static func dress(body: RigidBody3D, at := Vector3.ZERO) -> void:
	Made.mesh(body, Model.shared("cube", Machined.lantern.bind(Vector3.ONE * SIZE)), Transform3D(Basis.IDENTITY, at))
	Made.shape(body, Made.box(Vector3.ONE * SIZE, rounding(Vector3.ONE * SIZE)), Transform3D(Basis.IDENTITY, at))
