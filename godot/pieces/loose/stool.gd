@tool
class_name Stool
extends SlidingPiece
# A bundle of square steel beams lying the one way it slides, with light round the middle.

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
	var gap := 0.06
	# An even number up, for a gap in the middle.
	var n := Vector2i(2 * maxi(1, roundi(size.y / 0.7)), maxi(1, roundi(size.z / 0.36)))
	var beam := (Vector2(size.y, size.z) + Vector2(gap, gap)) / Vector2(n) - Vector2(gap, gap)
	for i in n.x:
		for j in n.y:
			var at := (Vector2(i, j) - Vector2(n - Vector2i.ONE) / 2) * (beam + Vector2(gap, gap))
			if i in [0, n.x - 1] or j in [0, n.y - 1]:
				m.put(Surf.rounded_box(Vector3(size.x, beam.x, beam.y), 0.03, 1), Paint.WHITE, Vector3(0, at.x, at.y))
			else:
				m.put(Surf.rounded_box(Vector3(size.x - 0.12, beam.x, beam.y), 0.03, 1), Paint.BLACK, Vector3(0, at.x, at.y))
	m.put(Surf.box(size - Vector3.ONE * 0.2), Paint.BLACK, Vector3.ZERO)
	m.put(Surf.box(Vector3(size.x - 0.1, gap * 0.5, size.z - 0.1)), Paint.LIGHT, Vector3.ZERO)
