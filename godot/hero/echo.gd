class_name Echo
extends AnimatableBody3D
# What the hero leaves of itself: it stands as the hero stood, in light, and weighs down what it stands on. One can walk
# through it. gather() calls it in.

const _LOOK := preload("res://hero/echo.tres")

var facing := 0.0

var _figure: Figure

@onready var _burst: GPUParticles3D = $Burst
@onready var _streak: MeshInstance3D = $Streak


# Takes its place and its pose from the hero's own figure.
func stand(at: Transform3D, of: Figure) -> void:
	global_position = at.origin
	facing = of.rotation.y
	_figure = Figure.new()
	add_child(_figure)
	_figure.rotation.y = facing
	_figure.pose_like(of)
	for part: MeshInstance3D in _figure.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _LOOK
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.restart()


# It is gone, in a streak of light from where the hero was to here.
func gather(from: Vector3) -> void:
	collision_layer = 0
	_figure.visible = false
	_burst.restart()
	var up := Vector3(0, 0.8, 0)
	var way := global_position - from
	if way.length() > 0.5:
		_streak.visible = true
		_streak.global_transform = Transform3D(Geo.upright(way.normalized()) * Basis.from_scale(Vector3(1, way.length(), 1)), from + up)
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_method(func(v: float) -> void: _streak.set_instance_shader_parameter(&"strength", v), 1.0, 0.0, 0.45)
	get_tree().create_timer(1.2).timeout.connect(queue_free)
