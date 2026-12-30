@tool
class_name Turntable
extends Platform
# A round platform that turns without stopping and takes along whatever is on it. Pieces put under it as children turn
# with it.

const _SIDES := 72

@export_range(1.5, 16, 0.5, "or_greater") var radius := 4.0:
	set(v):
		radius = maxf(v, 1)
		Made.again(self)
## Radians a second, anticlockwise from above.
@export_range(-4, 4, 0.1, "or_greater", "or_less") var speed := 0.8


func _ready() -> void:
	super()
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(delta: float) -> void:
	rotate_object_local(Vector3.UP, speed * delta)


func is_welded() -> bool:
	return false


func outline() -> PackedVector2Array:
	return Poly.circle(Vector2.ZERO, radius, _SIDES)


func _shaped() -> PlatformMesh:
	var m := PlatformMesh.new(2 * radius, 2 * radius)
	m.outline = outline()
	m.open = FRAME
	return m


# Its deck is a round grille, so its turning shows.
func _wear(made: PlatformMesh) -> void:
	super(made)
	Made.mesh(self, Model.shared("turntable %s" % radius, func(m: Model) -> void:
		Machined.grille(m, radius - FRAME, minf(radius * 0.25, 1))
		m.add(Surf.tube_side(radius - FRAME, THICKNESS, 96).turned(), Paint.BLACK, Transform3D(Basis.IDENTITY, Vector3(0, -THICKNESS / 2, 0)))))


func _lay(on: FloorMesh) -> void:
	on.lay([flat_loop(outline())])
