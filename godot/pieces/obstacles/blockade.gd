@tool
class_name Blockade
extends AnimatableBody3D
# A Barrier closed to a square: upright blades all round a black foot, under a thin rail.

const SIZE := Vector3(2, 1.5, 2)
const _RAIL := 0.08


func _ready() -> void:
	Made.mesh(self, Model.shared("blockade", _draw))
	Made.shape(self, Made.box(SIZE, 0.05), Transform3D(Basis.IDENTITY, Vector3(0, SIZE.y / 2, 0)))


static func _draw(m: Model) -> void:
	var foot := Machined.FOOT
	m.put(Surf.rounded_box(Vector3(SIZE.x, foot, SIZE.z), 0.025, 1), Paint.BLACK, Vector3(0, foot / 2, 0))
	Machined.blades_round(m, Vector2(SIZE.x, SIZE.z), foot, SIZE.y - _RAIL, 0.3)
	Machined.square(m, Vector2(SIZE.x - 0.12, SIZE.z - 0.12), SIZE.y - _RAIL / 2, _RAIL, Paint.WHITE)
	m.add(Surf.frame(SIZE.x - 0.7, SIZE.z - 0.7, 0.045), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, foot + 0.008, 0)))
