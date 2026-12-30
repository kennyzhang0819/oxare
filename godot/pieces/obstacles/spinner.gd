@tool
class_name Spinner
extends AnimatableBody3D
# A steel bar with striped ends, turning round a black hub at a steady speed.

const HEIGHT := 0.6
const _WIDTH := 0.4
const _HUB := 0.35
const _TIP := 0.8

@export_range(2, 40, 0.5, "or_greater") var length := 8.0:
	set(v):
		length = v
		Made.again(self)
## Radians a second, anticlockwise from above.
@export_range(-10, 10, 0.1) var speed := 1.2

@onready var _bar: AnimatableBody3D = $Bar


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(delta: float) -> void:
	_bar.rotate_y(speed * delta)


func _build() -> void:
	Made.clear(self)
	Made.clear(_bar)
	var h := HEIGHT + 0.05
	Made.mesh(self, Model.shared("spinner hub", func(m: Model) -> void: m.add(Surf.drum(_HUB, 0, h, 0.04), Paint.BLACK)))
	Made.shape(self, Made.cylinder(_HUB, h), Transform3D(Basis.IDENTITY, Vector3(0, h / 2, 0)))
	var size := Vector3(length, HEIGHT, _WIDTH)
	Made.mesh(_bar, Model.shared("spinner %s" % length, _draw_bar))
	Made.shape(_bar, Made.box(size))


func _draw_bar(m: Model) -> void:
	var gap := 0.04
	var middle := length - 2 * (_TIP + gap)
	m.add(Surf.box(Vector3(length - 0.2, HEIGHT - 0.1, _WIDTH - 0.1)), Paint.BLACK)
	m.add(Surf.rounded_box(Vector3(middle, HEIGHT, _WIDTH), 0.04, 2), Paint.STEEL)
	m.add(Surf.rect(middle - 0.3, 0.03), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, HEIGHT / 2 + Paint.OFF, 0)))
	for side: float in [1.0, -1.0]:
		m.put(Surf.rounded_box(Vector3(_TIP, HEIGHT, _WIDTH), 0.04, 2), Paint.STRIPES_BAR, Vector3(side * (length - _TIP) / 2, 0, 0))
