class_name Orbit
extends Node3D
# The player's eye on foot. It circles the hero at a distance and comes nearer when a wall is between them.

# What it looks at is this high over the hero's feet.
const _UP := 1.2
# How far it can look up and down.
const _MOST := Vector2(-0.12, 1.3)
# How fast it keeps up, over the ground and in height, so a jump does not shake it; and after the hero has gone far at once.
const _KEEPS := 16.0
const _RISES := 6.0
const _GLIDES := 7.0

@export var hero: Hero

# The way it looks: radians about the upright, 0 toward -z, and down.
var heading := 0.0
var down := 0.0

var _at := Vector3.ZERO
var _far := 1.0

@onready var _arm: SpringArm3D = $Arm


func look(to: float) -> void:
	heading = to
	down = deg_to_rad(Hero.MOVES.view_down)
	_at = hero.global_position


func turn(by: float, tilt := 0.0) -> void:
	heading += by
	down = clampf(down + tilt, _MOST.x, _MOST.y)


func zoom(by: float) -> void:
	_far = clampf(_far * by, 0.55, 2.2)


func _process(delta: float) -> void:
	var to := hero.get_global_transform_interpolated().origin
	var fast := _GLIDES if Vector2(to.x - _at.x, to.z - _at.z).length() > 1.6 else _KEEPS
	_at.x = lerpf(_at.x, to.x, 1 - exp(-fast * delta))
	_at.z = lerpf(_at.z, to.z, 1 - exp(-fast * delta))
	_at.y = lerpf(_at.y, to.y, 1 - exp(-_RISES * delta))
	global_position = _at + Vector3(0, _UP, 0)
	rotation = Vector3(-down, heading, 0)
	_arm.spring_length = Hero.MOVES.view_distance * _far
