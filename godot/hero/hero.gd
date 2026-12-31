class_name Hero
extends CharacterBody3D
# The one who is played on foot. Whoever plays it sets `way`, where it should go in the world, no longer than 1, and calls
# jump(). A Lantern it walks into it pushes. Its origin is between its feet.

# It fell out of the level: rooms stand on an endless plane, so it never does.
signal fell

const MOVES: Moves = preload("res://hero/moves.tres")
# Seconds its arms stay out after the last push.
const _ARMS := 0.12

var way := Vector3.ZERO

var _facing := 0.0
var _asked := INF
var _since := INF
var _pressing := false
var _pushed := INF
var _home := Transform3D.IDENTITY

@onready var _figure: Figure = $Figure


# Sets it down at rest.
func place(at: Transform3D) -> void:
	_home = at
	global_position = at.origin
	velocity = Vector3.ZERO
	_facing = at.basis.get_euler().y
	_figure.rotation.y = _facing
	reset_physics_interpolation()


# Asked for by the player: back to where it started, and every lantern to where that was, so nothing is ever stuck for good.
func fell_out() -> void:
	for one: Lantern in get_tree().get_nodes_in_group(&"lanterns"):
		if one.get_world_3d() == get_world_3d():
			one.go_home()
	place(_home)


# The end of a room: it drifts up out of the player's hands.
func float_up() -> void:
	set_physics_process(false)
	velocity = Vector3.ZERO
	_figure.grounded = false
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, ^"global_position:y", global_position.y + 2.2, 4)


func jump() -> void:
	_asked = 0
	_pressing = true


# Let go early, a jump is lower.
func end_jump() -> void:
	_pressing = false


func _physics_process(delta: float) -> void:
	var stood := is_on_floor()
	_since = 0.0 if stood else _since + delta
	_asked += delta
	_pushed += delta
	var flat := Vector3(velocity.x, 0, velocity.z)
	var want := way.limit_length(1) * MOVES.run_speed
	flat = flat.move_toward(want, (MOVES.air if not stood else MOVES.start if want else MOVES.stop) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if _asked < MOVES.early and _since < MOVES.late:
		velocity.y = sqrt(2 * MOVES.rise_gravity * MOVES.jump_height)
		_asked = INF
		_since = INF
	elif not stood:
		velocity.y -= (MOVES.rise_gravity if velocity.y > 0 and _pressing else MOVES.fall_gravity) * delta
	var fast := -velocity.y
	move_and_slide()
	if is_on_floor() and not stood and fast > 2:
		_figure.land(fast)
	_shove()
	if flat.length() > 0.4:
		_facing = rotate_toward(_facing, atan2(-flat.x, -flat.z), MOVES.turn * delta)


func _process(delta: float) -> void:
	_figure.rotation.y = lerp_angle(_figure.rotation.y, _facing, minf(30 * delta, 1))
	_figure.speed = Basis(Vector3.UP, -_figure.rotation.y) * velocity
	_figure.grounded = is_on_floor() or not is_physics_processing() and _figure.grounded
	_figure.pushing = _pushed < _ARMS
	_figure.move(delta)


# A lantern it walks into slides ahead of it, square to the side it is walked into.
func _shove() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var on := hit.get_collider() as Lantern
		if on and absf(hit.get_normal().y) < 0.3 and way.normalized().dot(-hit.get_normal()) > 0.5:
			on.shove(-hit.get_normal(), MOVES.shove * minf(way.length() * 1.5, 1))
			_pushed = 0
