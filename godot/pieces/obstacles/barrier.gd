@tool
class_name Barrier
extends AnimatableBody3D
# A louvre: a row of upright steel blades, each turned a little, between a black foot and a thin rail.

const WIDTH := 2.5
const HEIGHT := 1.4
const DEPTH := 0.5
const _FOOT := 0.14
const _RAIL := 0.07
const _BLADES := 8
const _TURN := deg_to_rad(38)


func _ready() -> void:
	Made.mesh(self, Model.shared("barrier", _draw))


static func _draw(m: Model) -> void:
	m.put(Surf.rounded_box(Vector3(WIDTH, _FOOT, DEPTH), 0.03, 1), Paint.BLACK, Vector3(0, _FOOT / 2, 0))
	m.put(Surf.rounded_box(Vector3(WIDTH, _RAIL, DEPTH * 0.5), 0.025, 1), Paint.WHITE, Vector3(0, HEIGHT - _RAIL / 2, 0))
	m.put(Surf.box(Vector3(WIDTH - 0.24, 0.028, 0.05)), Paint.LIGHT, Vector3(0, _FOOT + 0.01, 0))
	var h := HEIGHT - _FOOT - _RAIL
	for k in _BLADES:
		var x := (k - (_BLADES - 1) / 2.0) * (WIDTH - 0.36) / (_BLADES - 1)
		m.add(Surf.rounded_box(Vector3(0.05, h, DEPTH * 0.94), 0.02, 1), Paint.WHITE, Transform3D(Basis(Vector3.UP, _TURN), Vector3(x, _FOOT + h / 2, 0)))
