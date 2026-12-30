@tool
class_name Pillar
extends AnimatableBody3D
# Straight rods leaning round between a black foot and a hoop, so they draw in to a waist.

# Where the ball meets it, a little up from the foot.
const RADIUS := 0.56
const HEIGHT := 2.6
const _ENDS := 0.66
const _TURN := deg_to_rad(110)


func _ready() -> void:
	Made.mesh(self, Model.shared("pillar", _draw))
	Made.shape(self, Made.cylinder(RADIUS, HEIGHT, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT / 2, 0)))


static func _draw(m: Model) -> void:
	var foot := Machined.FOOT
	m.add(Surf.drum(_ENDS + 0.06, 0, foot, 0.025), Paint.BLACK)
	Machined.rods_round(m, _ENDS, foot, HEIGHT - 0.03, 16, _TURN)
	m.put(Machined.hoop(_ENDS), Paint.WHITE, Vector3(0, HEIGHT - 0.034, 0))
	m.put(Machined.hoop(_ENDS * cos(_TURN / 2) + 0.05), Paint.BLACK, Vector3(0, (foot + HEIGHT) / 2, 0))
	m.add(Surf.ring(_ENDS - 0.07, _ENDS - 0.11, 64), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, foot + Paint.OFF, 0)))
