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
	return m


# On its deck, two rings cut into it and three lines of light from one to the other, so its turning shows.
func _wear(made: PlatformMesh) -> void:
	super(made)
	Made.mesh(self, Model.shared("turntable %s" % radius, func(m: Model) -> void:
		var flat := func(layer: int) -> Transform3D: return Transform3D(Surf.FLAT, Vector3(0, Paint.OFF + layer * Paint.LAYER, 0))
		var inner := radius * 0.28
		var outer := radius - LIP - 0.35
		for r: float in [inner, outer]:
			m.add(Surf.ring(r + 0.03, r - 0.03, 96), Paint.BLACK, flat.call(0))
		for k in 3:
			m.add(Surf.rect(0.035, outer - inner - 0.3), Paint.LIGHT, Transform3D(Basis(Vector3.UP, k * TAU / 3)) * Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, -(inner + outer) / 2)))), Transform3D.IDENTITY, false)


func _lay(on: FloorMesh) -> void:
	on.lay([flat_loop(outline())])
