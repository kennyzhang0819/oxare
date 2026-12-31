class_name Hero
extends CharacterBody3D
# The one who is played on foot. Whoever plays it sets `way`, where it should go in the world, no longer than 1, and calls
# jump(), use() and echo(). use() takes up a Lantern or puts it down; echo() leaves an Echo where it stands, or goes back
# to the one it left, with whatever it holds. Its origin is between its feet.

# It fell out of the level: rooms stand on an endless plane, so it never does.
signal fell
# What use() and echo() would do now may have changed.
signal hands_changed

const MOVES: Moves = preload("res://hero/moves.tres")
const _ECHO := preload("res://hero/echo.tscn")
# How near a lantern has to be to be taken up, how far ahead it is put down, and the most it is lifted for that.
const _NEAR := 1.75
const _AHEAD: Array[float] = [0.98, 1.15, 0.86]
const _LIFT := 1.6
# Where what it holds floats, over the halo.
const _HELD := 1.56
# A plate this near takes what is put down by it.
const _SNAP := 0.9
# It reaches from this high, and never through a wall or a shut gate.
const _REACHES_FROM := 1.5

var way := Vector3.ZERO
var held: Lantern
var left: Echo

var _facing := 0.0
var _asked := INF
var _since := INF
var _pressing := false
# It was set down somewhere else: is_on_floor() still speaks of where it was.
var _moved := false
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


# Asked for by the player: back to where it started, without an echo, and every lantern where that was. So nothing is ever
# out of reach for good.
func fell_out() -> void:
	held = null
	for one: Lantern in get_tree().get_nodes_in_group(&"lanterns"):
		if one.get_world_3d() == get_world_3d():
			one.put_down(one.home)
	if left:
		left.gather(global_position)
		left = null
	place(_home)
	hands_changed.emit()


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
	var stood := is_on_floor() and not _moved
	_moved = false
	_since = 0.0 if stood else _since + delta
	_asked += delta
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
	if held:
		var to := global_position + Vector3(0, _HELD, 0)
		held.global_position = held.global_position.lerp(to, minf(20 * delta, 1))


func _process(delta: float) -> void:
	_figure.rotation.y = lerp_angle(_figure.rotation.y, _facing, minf(30 * delta, 1))
	_figure.speed = Basis(Vector3.UP, -_figure.rotation.y) * velocity
	_figure.grounded = is_on_floor() or not is_physics_processing() and _figure.grounded
	_figure.holding = held != null
	_figure.move(delta)


# A lantern it walks into slides ahead of it, square to the side it is walked into.
func _shove() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var on := hit.get_collider() as Lantern
		if on and absf(hit.get_normal().y) < 0.3 and way.dot(-hit.get_normal()) > 0.5:
			on.shove(-hit.get_normal(), MOVES.shove)


# --- What it holds ---

func use() -> void:
	if held:
		var at := _place_ahead()
		if at != Vector3.INF:
			_put(at)
	else:
		var to := within_reach()
		if to:
			held = to
			to.take_up(self)
	hands_changed.emit()


# The lantern it would take up: the highest one near and not behind it.
func within_reach() -> Lantern:
	var best: Lantern
	var most := -INF
	for one: Lantern in get_tree().get_nodes_in_group(&"lanterns"):
		if not one.is_inside_tree() or one.get_world_3d() != get_world_3d():
			continue
		var off := one.global_position - global_position
		var flat := Vector2(off.x, off.z)
		if flat.length() > _NEAR or off.y > 1.7 or off.y < -1.1:
			continue
		var ahead := flat.normalized().dot(Vector2(-sin(_facing), -cos(_facing))) if flat.length() > 0.3 else 1.0
		var worth := ahead - flat.length() * 0.4 + off.y * 0.8
		if ahead > -0.2 and worth > most and _can_reach(one.global_position, one):
			most = worth
			best = one
	return best


# Free room ahead for what it holds, on whatever is there if that is not too high; INF if there is none.
func _place_ahead() -> Vector3:
	var space := get_world_3d().direct_space_state
	var ahead := Vector3(-sin(_facing), 0, -cos(_facing))
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * (Lantern.SIZE - 0.06)
	for far in _AHEAD:
		var at := global_position + ahead * far
		for plate: Plate in get_tree().get_nodes_in_group(&"plates"):
			var off := plate.global_position - at
			if plate.get_world_3d() == get_world_3d() and Vector2(off.x, off.z).length() < _SNAP and absf(off.y) < 0.3 and Vector2(plate.global_position.x - global_position.x, plate.global_position.z - global_position.z).length() > 0.78:
				at = Vector3(plate.global_position.x, at.y, plate.global_position.z)
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * (_LIFT + 0.3), at + Vector3.DOWN * 3, Layers.FLOOR | Layers.SOLID | Layers.PROP, [get_rid()])
		var under := space.intersect_ray(down)
		if not under or under.position.y > global_position.y + _LIFT:
			continue
		at.y = under.position.y
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = box
		room.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (Lantern.SIZE / 2 + 0.03))
		room.collision_mask = Layers.SOLID | Layers.PROP | Layers.BALL
		if space.intersect_shape(room, 1).is_empty() and _can_reach(at):
			return at
	return Vector3.INF


# Nothing is between it and a lantern at `at`, but the lantern.
func _can_reach(at: Vector3, one: Lantern = null) -> bool:
	var but: Array[RID] = [get_rid()]
	if one:
		but.append(one.get_rid())
	var from := global_position + Vector3.UP * _REACHES_FROM
	var ray := PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * Lantern.SIZE / 2, Layers.FLOOR | Layers.SOLID, but)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _put(at: Vector3) -> void:
	var one := held
	held = null
	one.put_down(at)


# --- Its echo ---

func echo() -> void:
	if left == null:
		left = _ECHO.instantiate()
		get_parent().add_child(left)
		left.stand(global_transform.translated_local(Vector3.ZERO), _figure)
	else:
		var from := global_position
		var to := left.global_position
		_facing = left.facing
		left.gather(from)
		left = null
		global_position = to
		velocity = Vector3.ZERO
		# Or it could jump again from an echo it left in the air.
		_since = INF
		_moved = true
		_figure.rotation.y = _facing
		if held:
			held.global_position = to + Vector3(0, _HELD, 0)
			held.reset_physics_interpolation()
		reset_physics_interpolation()
	hands_changed.emit()
