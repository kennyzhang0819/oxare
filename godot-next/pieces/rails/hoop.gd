@tool
class_name Hoop
extends AnimatableBody3D
# A ring of rail standing on the surface to jump or roll through, facing along z.


func _ready() -> void:
	# A hair up, so the bottom of its opening clears the floor.
	var at := Transform3D(Basis.IDENTITY, Vector3(0, Tube.RADIUS + 0.01, 0))
	Made.mesh(self, Model.shared("hoop", func(m: Model) -> void: Tube.draw_ring(m, Vector3.BACK)), at)
	Made.shape(self, Made.surface(Geo.torus(Tube.RING_R, Tube.RING_T, 16, 48, Vector3.BACK)), at)
