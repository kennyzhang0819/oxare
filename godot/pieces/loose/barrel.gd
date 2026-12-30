@tool
class_name Barrel
extends Prop
# An iron drum, steel at both ends, with a white ring inside each.

@export_range(0.2, 5, 0.05, "or_greater") var radius := 0.4:
	set(v):
		radius = v
		Made.again(self)
@export_range(0.4, 10, 0.1, "or_greater") var height := 1.4:
	set(v):
		height = v
		Made.again(self)


func _build() -> void:
	Made.clear(self)
	var at := Transform3D(Basis.IDENTITY, Vector3(0, height / 2, 0))
	Made.mesh(self, Model.shared("barrel %s %s" % [radius, height], _draw), at)
	Made.shape(self, Made.cylinder(radius, height, _round()), at)


func _round() -> float:
	return rounding(Vector3(2 * radius, height, 2 * radius))


func _draw(m: Model) -> void:
	var rr := _round()
	var h := height
	var end := minf(0.2, h * 0.2)
	m.add(Surf.drum(radius, -h / 2, h / 2, rr), Paint.IRON)
	for s: float in [-1.0, 1.0]:
		m.put(Surf.disc(radius - rr, 48, s > 0), Paint.STEEL, Vector3(0, s * (h / 2 + Paint.OFF / 2), 0))
		m.put(Surf.tube_side(radius + Paint.OFF, end - rr, 48), Paint.STEEL, Vector3(0, s * (h / 2 - (end + rr) / 2), 0))
		m.put(Surf.tube_side(radius + Paint.OFF, 0.06, 48), Paint.WHITE, Vector3(0, s * (h / 2 - end - 0.09), 0))
