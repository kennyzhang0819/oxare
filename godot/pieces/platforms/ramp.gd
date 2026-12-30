@tool
class_name Ramp
extends Platform
# A slope from its near end (+z), at its own height, to its far one: a level landing at each end, an S-curve between.

const _LANDING := 0.25

## Width (x) and length (z), in units.
@export var size := Vector2(8, 24):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)
## How much higher its far end is; negative goes down.
@export_range(-20, 20, 1, "or_greater", "or_less") var rise := 4.0:
	set(v):
		rise = v
		Made.again(self)


# Height at fraction `t` along it from the near end.
func height_at(t: float) -> float:
	return rise * smoothstep(_LANDING, 1 - _LANDING, t)


func _shaped() -> PlatformMesh:
	var m := PlatformMesh.new(size.y, size.x)
	m.rise = height_at
	return m


func _wear(made: PlatformMesh) -> void:
	# Built along x; it runs along -z.
	made.pos = Transform3D(Basis(Vector3.UP, PI / 2)) * made.pos
	super(made)


func _lay(on: FloorMesh) -> void:
	var n := maxi(1, ceili(size.y))
	var h := size / 2
	for i in n:
		var loop := PackedVector3Array()
		for q: Vector2 in [Vector2(-h.x, i), Vector2(h.x, i), Vector2(h.x, i + 1), Vector2(-h.x, i + 1)]:
			loop.push_back(Vector3(q.x, height_at(q.y / n), h.y - (q.y / n) * size.y))
		on.lay([loop], Poly.rect(size.x, size.y))
