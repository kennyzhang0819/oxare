@tool
class_name Goal
extends AnimatableBody3D
# The end of the level: a black disc with rings of light in it, under a tall beam of light. Touching the beam anywhere along its
# height wins, in the air or not.

signal reached

const RADIUS := 1.0
const _DISC := 0.1
const _BEAM := 20.0

@onready var _beam: Area3D = $Beam
@onready var _burst: GPUParticles3D = $Burst


func _ready() -> void:
	Made.mesh(self, Model.shared("goal", _draw))
	Made.mesh(self, Model.shared("goal beam", _draw_beam), Transform3D.IDENTITY, false)
	Made.shape(self, Made.surface(Geo.torus(RADIUS + 0.06, 0.07)), Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)))
	_beam.body_entered.connect(func(body: Node) -> void:
		if body is Ball:
			_burst.restart()
			reached.emit())


static func _draw(m: Model) -> void:
	m.put(Surf.cylinder(RADIUS, _DISC, 64), Paint.BLACK, Vector3(0, _DISC / 2, 0))
	m.put(Surf.smooth(Geo.torus(RADIUS + 0.06, 0.07)), Paint.STEEL, Vector3(0, 0.08, 0))
	for r: float in [0.92, 0.6, 0.28]:
		m.add(Surf.ring(r, r - 0.035, 64), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, _DISC + Paint.OFF, 0)))


static func _draw_beam(m: Model) -> void:
	for k: float in [0.7, 0.3]:
		m.put(Surf.tube_side(RADIUS * k, _BEAM, 32), Paint.BEAM, Vector3(0, _BEAM / 2, 0))
