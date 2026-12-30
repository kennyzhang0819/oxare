@tool
class_name Stool
extends SlidingPiece
# A case that slides one way only, marked < > on top and on the sides it slides past.

@export var size := Vector3(2, 1.2, 1):
	set(v):
		size = v.max(Vector3.ONE * 0.2)
		Made.again(self)


func _block_size() -> Vector3:
	return size


func _lift() -> float:
	return size.y / 2 + 0.02


func _dress(body: RigidBody3D) -> void:
	Made.mesh(body, Model.shared("stool %s" % size, _draw))
	Made.shape(body, Made.box(size, Prop.rounding(size)))


func _draw(m: Model) -> void:
	m.add(Surf.rounded_box(size, Prop.rounding(size), 3), Paint.CASE)
	var tip := minf(size.x * 0.24, 0.6)
	var w := minf(0.34, minf(size.y, size.z) * 0.34)
	Machined.sideways(m, Transform3D(Surf.FLAT, Vector3(0, size.y / 2 + Paint.OFF, 0)), tip, w, w * 0.2)
	for yaw: float in [0.0, PI]:
		var b := Basis(Vector3.UP, yaw)
		Machined.sideways(m, Transform3D(b, b * Vector3(0, 0, size.z / 2 + Paint.OFF)), tip, w, w * 0.2)
