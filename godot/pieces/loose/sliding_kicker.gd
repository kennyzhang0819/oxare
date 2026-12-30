@tool
class_name SlidingKicker
extends SlidingPiece
# A kicker on a track across the lane: shove it where it is needed. Its strips are green, with < > chevrons at its foot.

## Width, height and length of the slope.
@export var size := Vector3(2.5, 1, 3):
	set(v):
		size = v.max(Vector3.ONE * 0.2)
		Made.again(self)
## Length of level deck past the high edge.
@export_range(0, 20, 0.5, "or_greater") var deck := 0.0:
	set(v):
		deck = v
		Made.again(self)


func _wedge() -> Wedge:
	var w := Wedge.new(size, deck)
	w.chevrons = true
	w.paint_strip = Paint.LIGHT_LOOSE
	return w


func _block_size() -> Vector3:
	return size + Vector3(0, 0, deck)


func _lift() -> float:
	return 0.0


func _dress(body: RigidBody3D) -> void:
	var w := _wedge()
	Made.mesh(body, Model.shared(w.key(), w.draw))
	Made.shape(body, w.hull())
