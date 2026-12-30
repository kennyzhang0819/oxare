@tool
class_name Spinner
extends AnimatableBody3D
# Two rubber rollers at the ends of a slim double arm, sweeping round a low hub at a steady speed.

const HEIGHT := 0.6
const _HUB := 0.42
const _ROLLER := 0.34
const _TALL := 0.54
const _ROD := 0.045
const _APART := 0.13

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
	Made.mesh(self, Model.shared("spinner hub", func(m: Model) -> void:
		m.add(Surf.drum(_HUB, 0, 0.1, 0.03), Paint.BLACK)
		m.add(Surf.drum(0.2, 0.1, HEIGHT * 0.5 + 0.14, 0.03), Paint.WHITE)))
	Made.shape(self, Made.cylinder(0.2, HEIGHT * 0.5 + 0.14), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT * 0.25 + 0.07, 0)))
	Made.mesh(_bar, Model.shared("spinner %s" % length, _draw_bar))
	Made.shape(_bar, Made.box(Vector3(length - 2 * _ROLLER, 2 * _ROD, 2 * (_APART + _ROD))))
	for side: float in [1.0, -1.0]:
		Made.shape(_bar, Made.cylinder(_ROLLER, _TALL, 0.04), Transform3D(Basis.IDENTITY, Vector3(side * (length / 2 - _ROLLER), 0, 0)))


func _draw_bar(m: Model) -> void:
	for z: float in [-_APART, _APART]:
		m.add(Surf.cylinder(_ROD, length - 2 * _ROLLER, 12), Paint.WHITE, Transform3D(Surf.ALONG_X, Vector3(0, 0, z)))
	for side: float in [1.0, -1.0]:
		m.frame = Transform3D(Basis.IDENTITY, Vector3(side * (length / 2 - _ROLLER), 0, 0))
		m.add(Surf.drum(_ROLLER, -_TALL / 2 + 0.05, _TALL / 2 - 0.05, 0.05), Paint.RUBBER)
		for y: float in [-1.0, 1.0]:
			m.put(Surf.cylinder(_ROLLER * 0.78, 0.05, 32), Paint.WHITE, Vector3(0, y * (_TALL / 2 - 0.025), 0))
		m.add(Surf.ring(0.12, 0.09, 32), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, _TALL / 2 + Paint.OFF, 0)))
