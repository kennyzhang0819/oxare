@tool
class_name Barrel
extends Prop
# A round cage of thin rods with a core of light hanging in it.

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
	var half := height / 2
	var r := radius - Machined.ROD
	Machined.rods_round(m, r, -half, half, maxi(6, roundi(TAU * radius / Machined.STEP)))
	var n := Machined.steps(height, 0.45)
	for k in range(1, n):
		m.put(Machined.hoop(r, Machined.ROD), Paint.WHITE, Vector3(0, lerpf(-half, half, float(k) / n), 0))
	for s: float in [-1.0, 1.0]:
		m.add(Surf.drum(radius, minf(s * (half - 0.07), s * half), maxf(s * (half - 0.07), s * half), 0.02), Paint.WHITE)
	m.add(Machined.rod_between(Vector3(0, -half, 0), Vector3(0, half, 0), radius * 0.1, 12), Paint.LIGHT)
