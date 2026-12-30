@tool
class_name Spinner
extends AnimatableBody3D
# A Barrier turning on a hub at a steady speed, sweeping whatever is in its way.

const HEIGHT := 0.6
const _HUB := 0.3
const _THICK := 0.24
# How far off the surface it sweeps.
const _CLEAR := 0.05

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
		m.add(Surf.drum(_HUB, 0, _CLEAR + 0.02, 0.01), Paint.BLACK)
		m.add(Surf.cylinder(0.13, HEIGHT, 24), Paint.WHITE, Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT / 2, 0)))
		m.add(Surf.drum(_HUB, HEIGHT + 0.02, HEIGHT + 0.12, 0.03), Paint.BLACK)
		m.add(Surf.ring(_HUB * 0.7, _HUB * 0.7 - 0.035, 48), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, HEIGHT + 0.12 + Paint.OFF, 0)))))
	Made.shape(self, Made.cylinder(_HUB, HEIGHT + 0.12), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT / 2 + 0.06, 0)))
	var arm := Vector3(length, HEIGHT - _CLEAR, _THICK)
	_bar.position.y = _CLEAR
	Made.mesh(_bar, Model.shared("spinner %s" % length, Machined.barrier.bind(arm, 0.08)))
	Made.shape(_bar, Made.box(arm, 0.04), Transform3D(Basis.IDENTITY, Vector3(0, arm.y / 2, 0)))
