@tool
class_name Kicker
extends AnimatableBody3D
# A ramp of upright steel ribs the ball runs up, toward its far side (-z), and flies off.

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
## Width at the top, for a side kicker that throws the ball off the lane. 0 is as wide as its foot.
@export_range(0, 10, 0.05, "or_greater") var top_width := 0.0:
	set(v):
		top_width = minf(v, size.x)
		Made.again(self)
## Narrows on the other side.
@export var mirrored := false:
	set(v):
		mirrored = v
		Made.again(self)


func _ready() -> void:
	_build()


func _build() -> void:
	Made.clear(self)
	var w := Wedge.new(size, deck, top_width, mirrored)
	Made.mesh(self, Model.shared(w.key(), w.draw))
	Made.shape(self, w.hull())
