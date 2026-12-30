@tool
class_name Spinner
extends AnimatableBody3D
# A bar turning round a hub at a steady speed.

const HEIGHT := 0.6
const _WIDTH := 0.4
const _HUB := 0.35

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
	Made.mesh(self, Model.shared("spinner hub", func(m: Model) -> void: m.put(Surf.cylinder(_HUB, h, 48), Paint.TILES_SLATE, Vector3(0, h / 2, 0))))
	Made.shape(self, Made.cylinder(_HUB, h), Transform3D(Basis.IDENTITY, Vector3(0, h / 2, 0)))
	var size := Vector3(length, HEIGHT, _WIDTH)
	Made.mesh(_bar, Model.shared("spinner %s" % length, func(m: Model) -> void: m.add(Surf.box(size), Paint.SPINNER)))
	Made.shape(_bar, Made.box(size))
