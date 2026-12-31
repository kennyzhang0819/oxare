@tool
class_name Lantern
extends RigidBody3D
# A cage with a light in it, for the hero to push by walking into it: it weighs a Plate down, and is a step to stand on. It
# slides and falls but never tips over. Its origin is the middle of its underside.

const SIZE := 1.0
# Physics steps after the last push until it counts as let go.
const _LET_GO := 12
# How fast it goes on, pushed off a ledge: enough to leave room to get in behind it, however gently it went.
const _OVER := 3.2

## The colour of its light.
@export var hue := Paint.Hue.LIGHT:
	set(v):
		hue = v
		Made.again(self)

# Where it began.
var _home := Vector3.ZERO
var _shoved := -_LET_GO
var _way := Vector3.ZERO


func _ready() -> void:
	_build()
	add_to_group(&"lanterns")
	set_physics_process(not Engine.is_editor_hint())
	_home = global_position


func _build() -> void:
	Made.clear(self)
	var whole := Vector3.ONE * SIZE
	var look := Made.mesh(self, Model.shared("lantern", Machined.lantern.bind(whole)), Transform3D(Basis.IDENTITY, Vector3(0, SIZE / 2, 0)))
	look.set_instance_shader_parameter(&"hue", hue)
	Made.shape(self, Made.box(whole, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, SIZE / 2, 0)))


func shove(way: Vector3, speed: float) -> void:
	_shoved = Engine.get_physics_frames()
	var flat := Vector3(way.x, 0, way.z).normalized()
	_way = flat
	var along := linear_velocity.dot(flat)
	if along < speed:
		linear_velocity += flat * (speed - along)


func _physics_process(_delta: float) -> void:
	if linear_velocity.y < -1 and _way:
		linear_velocity = Vector3(_way.x * _OVER, linear_velocity.y, _way.z * _OVER)
		_way = Vector3.ZERO


# Drawn to the middle of a Plate it is on, once nobody pushes it.
func settle(at: Vector3) -> void:
	if Engine.get_physics_frames() - _shoved < _LET_GO:
		return
	var off := at - global_position
	linear_velocity = Vector3(off.x * 7, linear_velocity.y, off.z * 7)


func go_home() -> void:
	_way = Vector3.ZERO
	linear_velocity = Vector3.ZERO
	global_transform = Transform3D(Basis.IDENTITY, _home + Vector3(0, 0.02, 0))
	reset_physics_interpolation()
