@tool
class_name Blockade
extends AnimatableBody3D
# Four square towers of different heights standing close together, with light in the slits between them.

const SIZE := Vector3(2, 1.5, 2)
const _GAP := 0.13
const _HEIGHTS: Array[float] = [1.5, 1.1, 0.8, 1.3]


func _ready() -> void:
	Made.mesh(self, Model.shared("blockade", _draw))
	for k in 4:
		Made.shape(self, Made.box(_tower(k), 0.03), Transform3D(Basis.IDENTITY, _place(k)))


static func _tower(k: int) -> Vector3:
	return Vector3((SIZE.x - _GAP) / 2, _HEIGHTS[k], (SIZE.z - _GAP) / 2)


static func _place(k: int) -> Vector3:
	var t := _tower(k)
	return Vector3((t.x + _GAP) / 2 * (1 if k in [0, 3] else -1), t.y / 2, (t.z + _GAP) / 2 * (1 if k < 2 else -1))


static func _draw(m: Model) -> void:
	for k in 4:
		m.put(Surf.rounded_box(_tower(k), 0.03, 1), Paint.WHITE if k == 0 else Paint.IRON, _place(k))
	for yaw: float in [0.0, PI / 2]:
		m.add(Surf.box(Vector3(0.03, _HEIGHTS.min() - 0.16, SIZE.z - 0.3)), Paint.LIGHT, Transform3D(Basis(Vector3.UP, yaw), Vector3(0, (_HEIGHTS.min() - 0.16) / 2, 0)))
