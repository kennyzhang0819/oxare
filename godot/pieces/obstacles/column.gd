@tool
class_name Column
extends AnimatableBody3D
# A Tube's cage standing on its end: dark bars through white hoops, from a black foot, with a line of light up the middle.

const RADIUS := 0.8
const _HOOPS := 1.3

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
	var foot := Machined.FOOT
	var r := RADIUS - 0.04
	m.add(Surf.drum(RADIUS, 0, foot, 0.025), Paint.BLACK)
	Machined.rods_round(m, r - 0.03, foot, height, 12, 0, Paint.IRON)
	var n := Machined.steps(height - foot, _HOOPS)
	for k in range(1, n + 1):
		m.put(Machined.hoop(r), Paint.WHITE, Vector3(0, lerpf(foot, height - 0.034, float(k) / n), 0))
	m.add(Machined.rod_between(Vector3(0, foot, 0), Vector3(0, height, 0), 0.055, 16), Paint.LIGHT)
