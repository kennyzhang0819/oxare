@tool
class_name Pillar
extends AnimatableBody3D
# A square steel column wrung round on its way up, over a ring of light.

const RADIUS := 0.56
const HEIGHT := 2.6
const _SIDE := 0.92
const _TURN := deg_to_rad(80)


func _ready() -> void:
	Made.mesh(self, Model.shared("pillar", _draw))


static func _draw(m: Model) -> void:
	m.put(Surf.twisted(_SIDE, HEIGHT - 0.06, _TURN), Paint.WHITE, Vector3(0, 0.06, 0))
	m.put(Surf.cylinder(0.36, 0.06, 32), Paint.BLACK, Vector3(0, 0.03, 0))
	m.add(Surf.ring(0.74, 0.7, 64), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))
