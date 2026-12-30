@tool
class_name Blockade
extends AnimatableBody3D
# A squat white block with a lit circuit panel on every side.

const SIZE := Vector3(2, 1.5, 2)


func _ready() -> void:
	Made.mesh(self, Model.shared("blockade", _draw))


static func _draw(m: Model) -> void:
	m.put(Surf.rounded_box(SIZE, 0.18), Paint.WHITE, Vector3(0, SIZE.y / 2, 0))
	m.add(Surf.rect(SIZE.x - 0.7, SIZE.z - 0.7), Paint.SLATE, Transform3D(Surf.FLAT, Vector3(0, SIZE.y + Paint.OFF, 0)))
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI / 2)
		m.add(Surf.rect(SIZE.x - 0.4, SIZE.y - 0.4), Paint.BLOCKADE_SIDE, Transform3D(turn, turn * Vector3(0, SIZE.y / 2, SIZE.z / 2 + Paint.OFF)))
