@tool
class_name Barrier
extends AnimatableBody3D
# Three thick slats, one over the other, standing on two short legs, with a line of light under the top one.

const WIDTH := 2.5
const HEIGHT := 1.4
const DEPTH := 0.5
const LEG := 0.16
const LEG_X := 0.4
const LEG_R := 0.12
const _SLATS := 3
const _GAP := 0.1


func _ready() -> void:
	Made.mesh(self, Model.shared("barrier", _draw))


static func _draw(m: Model) -> void:
	var h := HEIGHT - LEG
	var slat := (h - (_SLATS - 1) * _GAP) / _SLATS
	for k in _SLATS:
		m.put(Surf.rounded_box(Vector3(WIDTH, slat, DEPTH), 0.09), Paint.STEEL if k == _SLATS - 1 else Paint.IRON, Vector3(0, LEG + slat / 2 + k * (slat + _GAP), 0))
	m.put(Surf.box(Vector3(WIDTH - 0.3, h - 0.2, DEPTH - 0.16)), Paint.BLACK, Vector3(0, LEG + h / 2, 0))
	m.put(Surf.box(Vector3(WIDTH - 0.27, 0.028, DEPTH - 0.13)), Paint.LIGHT, Vector3(0, HEIGHT - slat - _GAP / 2, 0))
	for x: float in [LEG_X, -LEG_X]:
		m.put(Surf.cylinder(LEG_R, LEG + 0.1, 24), Paint.BLACK, Vector3(x, (LEG + 0.1) / 2, 0))
