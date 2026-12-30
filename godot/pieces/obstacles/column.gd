@tool
class_name Column
extends AnimatableBody3D
# A white drum with eight slate strips down it, a pale foot and head with a cyan band just inside each, and every four
# units up a pale band between two cyan lines.

const RADIUS := 0.8

@export_range(1, 40, 0.5, "or_greater") var height := 4.0:
	set(v):
		height = v
		Made.again(self)


func _ready() -> void:
	_build()


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("column %s" % height, _draw))
	Made.shape(self, Made.cylinder(RADIUS, height), Transform3D(Basis.IDENTITY, Vector3(0, height / 2, 0)))


func _draw(m: Model) -> void:
	var h := height
	m.put(Surf.tube_side(RADIUS, h, 48), Paint.BODY, Vector3(0, h / 2, 0))
	m.put(Surf.disc(RADIUS, 48), Paint.PANEL, Vector3(0, h, 0))
	m.add(Surf.disc(RADIUS, 48, false), Paint.PANEL)
	for k in 8:
		m.put(Surf.tube_side(RADIUS + Paint.OFF / 2, h, 2, k * PI / 4, 0.08), Paint.PANEL, Vector3(0, h / 2, 0))
	_band(m, 0, 0.18, Paint.TRIM)
	_band(m, 0.26, 0.36, Paint.LIGHT)
	_band(m, h - 0.18, h, Paint.TRIM)
	_band(m, h - 0.36, h - 0.26, Paint.LIGHT)
	var y := 4.0
	while y <= h - 0.6:
		_band(m, y - 0.24, y - 0.16, Paint.LIGHT)
		_band(m, y - 0.12, y + 0.12, Paint.TRIM)
		_band(m, y + 0.16, y + 0.24, Paint.LIGHT)
		y += 4


func _band(m: Model, y0: float, y1: float, paint: Material) -> void:
	if y0 >= 0 and y1 <= height and y1 > y0:
		m.put(Surf.tube_side(RADIUS + Paint.OFF, y1 - y0, 48), paint, Vector3(0, (y0 + y1) / 2, 0))
