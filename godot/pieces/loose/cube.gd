@tool
class_name Cube
extends Prop
# A Crate as big as the ball.

const SIZE := 1.0


func _build() -> void:
	Made.clear(self)
	var whole := Vector3.ONE * SIZE
	var at := Transform3D(Basis.IDENTITY, Vector3(0, SIZE / 2, 0))
	Made.mesh(self, Model.shared("cube", Machined.lantern.bind(whole)), at)
	Made.shape(self, Made.box(whole, rounding(whole)), at)
