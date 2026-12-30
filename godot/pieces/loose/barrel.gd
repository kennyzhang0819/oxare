@tool
class_name Barrel
extends Prop
# Steel discs stacked on a thinner dark core.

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
	var gap := 0.08
	var n := maxi(2, roundi(height / 0.24))
	var thick := (height + gap) / n - gap
	for k in n:
		var y := k * (thick + gap) - height / 2
		m.add(Surf.drum(radius, y, y + thick, minf(0.03, thick / 3)), Paint.WHITE)
	m.put(Surf.tube_side(radius * 0.7, height - thick, 32), Paint.BLACK, Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		var ring := Surf.ring(radius * 0.5, radius * 0.5 - 0.035, 48)
		m.add(ring if s > 0 else ring.turned(), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, s * (height / 2 + Paint.OFF), 0)))
