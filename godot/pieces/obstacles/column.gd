@tool
class_name Column
extends AnimatableBody3D
# An open mast: four slim iron legs tied by thin steel plates, a line of light running up the middle.

const RADIUS := 0.8
const _LEG := 0.2
const _SIDE := 1.2
const _TIE := 2.0

@export_range(1, 40, 0.5, "or_greater") var height := 4.0:
	set(v):
		height = v
		Made.again(self)


func _ready() -> void:
	_build()


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("column %s" % height, _draw))
	Made.shape(self, Made.box(Vector3(_SIDE, height, _SIDE), 0.04), Transform3D(Basis.IDENTITY, Vector3(0, height / 2, 0)))


func _draw(m: Model) -> void:
	var h := height
	var out := (_SIDE - _LEG) / 2
	for x: float in [-out, out]:
		for z: float in [-out, out]:
			m.put(Surf.rounded_box(Vector3(_LEG, h, _LEG), 0.025, 1), Paint.IRON, Vector3(x, h / 2, z))
	var n := maxi(1, roundi((h - 0.1) / _TIE))
	for k in n + 1:
		m.put(Surf.rounded_box(Vector3(_SIDE, 0.07, _SIDE), 0.025, 1), Paint.WHITE, Vector3(0, 0.035 + k * (h - 0.07) / n, 0))
	m.put(Surf.cylinder(0.025, h - 0.1, 10), Paint.LIGHT, Vector3(0, h / 2, 0))
