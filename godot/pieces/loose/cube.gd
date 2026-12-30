@tool
class_name Cube
extends Prop
# A case as big as the ball.

const SIZE := 1.0


func _build() -> void:
	Made.clear(self)
	dress(self, Vector3(0, SIZE / 2, 0))


# Its look and shape, its middle at `at`: a Gate hangs one too.
static func dress(body: RigidBody3D, at := Vector3.ZERO) -> void:
	var place := Transform3D(Basis.IDENTITY, at)
	Made.mesh(body, Model.shared("cube", _draw), place)
	Made.shape(body, Made.box(Vector3.ONE * SIZE, rounding(Vector3.ONE * SIZE)), place)


static func _draw(m: Model) -> void:
	m.add(Surf.rounded_box(Vector3.ONE * SIZE, rounding(Vector3.ONE * SIZE), 3), Paint.CASE)
