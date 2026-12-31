@tool
class_name Lantern
extends RigidBody3D
# A cage with a light in it, for the hero to carry: it weighs a Plate down, and is a step to stand on. It slides when it is
# walked into but never tips over. Its origin is the middle of its underside.

const SIZE := 1.0
# How big it is while it is carried.
const _SMALL := 0.5

## The colour of its light.
@export var hue := Paint.Hue.LIGHT:
	set(v):
		hue = v
		Made.again(self)

# Where it began.
var home := Vector3.ZERO

var _look: MeshInstance3D
var _held := false


func _ready() -> void:
	_build()
	add_to_group(&"lanterns")
	set_process(not Engine.is_editor_hint())
	home = global_position


func _build() -> void:
	Made.clear(self)
	var whole := Vector3.ONE * SIZE
	_look = Made.mesh(self, Model.shared("lantern", Machined.lantern.bind(whole)), Transform3D(Basis.IDENTITY, Vector3(0, SIZE / 2, 0)))
	_look.set_instance_shader_parameter(&"hue", hue)
	Made.shape(self, Made.box(whole, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, SIZE / 2, 0)))


func shove(way: Vector3, speed: float) -> void:
	var flat := Vector3(way.x, 0, way.z).normalized()
	var along := linear_velocity.dot(flat)
	if along < speed:
		linear_velocity += flat * (speed - along)


func take_up(_by: Hero) -> void:
	_held = true
	freeze = true
	collision_layer = 0
	collision_mask = 0
	_grow(_SMALL)


func put_down(at: Vector3) -> void:
	global_transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.02, 0))
	reset_physics_interpolation()
	_held = false
	collision_layer = Layers.PROP
	collision_mask = Layers.ALL
	freeze = false
	linear_velocity = Vector3.ZERO
	_grow(1)


func _grow(to: float) -> void:
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_look, ^"scale", Vector3.ONE * to, 0.22)


# Carried, it turns slowly; set down, it is square again.
func _process(delta: float) -> void:
	if _held:
		_look.rotation.y += 1.4 * delta
	else:
		_look.rotation.y = lerp_angle(_look.rotation.y, 0, minf(14 * delta, 1))
