@tool
class_name Column
extends AnimatableBody3D
# A tall iron drum with a steel band and a ring of light at each end, and a black seam every two units up.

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
	m.add(Surf.drum(RADIUS, 0, h, 0.04), Paint.IRON)
	for end: float in [0.0, 1.0]:
		var y := func(from_end: float) -> float: return absf(end * h - from_end)
		_band(m, y.call(0.05), y.call(0.3), Paint.STEEL)
		_band(m, y.call(0.4), y.call(0.43), Paint.LIGHT)
	var seam := 2.0
	while seam <= h - 0.7:
		_band(m, seam - 0.02, seam + 0.02, Paint.BLACK)
		seam += 2


func _band(m: Model, a: float, b: float, paint: Material) -> void:
	m.put(Surf.tube_side(RADIUS + Paint.OFF, absf(b - a), 48), paint, Vector3(0, (a + b) / 2, 0))
