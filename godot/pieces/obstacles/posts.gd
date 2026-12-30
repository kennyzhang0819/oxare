@tool
class_name Posts
extends AnimatableBody3D
# A field of slim posts to weave through, each a small Column. Its origin is on the surface, in the middle of them.

const RADIUS := 0.17
const HEIGHT := 0.95

## How many across (x), and how many rows of them (z).
@export var count := Vector2i(4, 3):
	set(v):
		count = v.max(Vector2i.ONE)
		Made.again(self)
## From one to the next, both ways.
@export_range(1.4, 6, 0.1, "or_greater") var spacing := 2.0:
	set(v):
		spacing = v
		Made.again(self)
## Every other row is shifted half a step, with one post fewer.
@export var staggered := true:
	set(v):
		staggered = v
		Made.again(self)


func _ready() -> void:
	_build()


func places() -> PackedVector3Array:
	var out := PackedVector3Array()
	for row in count.y:
		var n := count.x - (1 if staggered and row % 2 else 0)
		for k in n:
			out.push_back(Vector3(k - (n - 1) / 2.0, 0, row - (count.y - 1) / 2.0) * spacing)
	return out


func _build() -> void:
	Made.clear(self)
	var solid := Made.cylinder(RADIUS, HEIGHT, 0.03)
	for at in places():
		Made.shape(self, solid, Transform3D(Basis.IDENTITY, at + Vector3(0, HEIGHT / 2, 0)))
	Made.mesh(self, Model.shared("posts %s %s %s" % [count, spacing, staggered], _draw))


func _draw(m: Model) -> void:
	var foot := Machined.FOOT
	for at in places():
		m.frame = Transform3D(Basis.IDENTITY, at)
		m.add(Surf.drum(RADIUS + 0.03, 0, foot, 0.025, 24), Paint.BLACK)
		for k in 6:
			var side := Vector3(sin(k * TAU / 6), 0, cos(k * TAU / 6)) * (RADIUS - 0.03)
			m.add(Machined.rod_between(side + Vector3(0, foot, 0), side + Vector3(0, HEIGHT - 0.05, 0), 0.022, 6), Paint.WHITE)
		m.add(Surf.drum(RADIUS, HEIGHT - 0.06, HEIGHT, 0.02, 24), Paint.WHITE)
		m.add(Surf.ring(RADIUS + 0.005, RADIUS - 0.02, 24), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, foot + Paint.OFF, 0)))
