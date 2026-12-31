class_name Ball
extends RigidBody3D
# The player's ball. Whoever plays it sets `throttle` and `heading`; pieces throw, launch and pull it. It steps after every
# piece (process_physics_priority), so what they did to it this step is in the speed it remembers.

signal fell
# A speed pad has just shot it off this way.
signal boosted(way: Vector3)

const RADIUS := 0.5
const FEEL: Feel = preload("res://ball/feel.tres")
const _LOOK_DOWN := RADIUS * 1.6 + 0.1
# It throws up a puff where it comes down at least this fast, and the most of one at three times that.
const _HARD := 2.2
# It leaves streaks behind from this many times the speed it rolls at by itself.
const _FAST := 1.25

# From -1 to 1, along `heading`: radians about the upright, 0 toward -z.
var throttle := 0.0
var heading := 0.0

# Where it was set down, and whether it is on its way back there.
var _home: Transform3D
var _going_home := false
# Its velocity going into the last step, to tell how fast it met what it hit.
var _came := Vector3.ZERO
# How fast what it rests on moves, and how hard it is pressed against a wall it can cling to.
var _carry := Vector3.ZERO
var _press := 0.0
var _tube: Tube
var _grounded := false

@onready var _landing: GPUParticles3D = $Landing
@onready var _streaks: GPUParticles3D = $Streaks


func _ready() -> void:
	_home = global_transform
	_feel()
	FEEL.changed.connect(_feel)


func _feel() -> void:
	linear_damp = FEEL.linear_damping
	angular_damp = FEEL.angular_damping


func _process(_delta: float) -> void:
	_streaks.emitting = linear_velocity.length() > _FAST * FEEL.max_speed
	if _streaks.emitting:
		var steep := absf(linear_velocity.normalized().y) > 0.99
		_streaks.global_transform = Transform3D(Basis.looking_at(linear_velocity, Vector3.RIGHT if steep else Vector3.UP), get_global_transform_interpolated().origin)


# Sets it down at rest.
func place(at: Transform3D) -> void:
	_home = at
	global_transform = at
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()


# From now on it comes back here, when it falls.
func come_back_to(at: Vector3) -> void:
	_home.origin = at


# Back to where it was set down, or the last star it collected.
func go_home() -> void:
	_going_home = true


# The end of a level: it drifts up out of the player's hands.
func float_up() -> void:
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	set_deferred(&"freeze", true)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "global_position:y", global_position.y + 3, 4)


# The level calls it when it falls out of the bottom.
func fell_out() -> void:
	go_home()
	fell.emit()


# --- What the last step did ---

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _going_home:
		_going_home = false
		state.transform = Transform3D(state.transform.basis, _home.origin)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_came = Vector3.ZERO
		reset_physics_interpolation.call_deferred()
		return
	_carry = Vector3.ZERO
	_press = 0
	var was_grounded := _grounded
	_grounded = false
	for i in state.get_contact_count():
		var piece := _piece_of(state.get_contact_collider_object(i))
		var normal := state.get_contact_local_normal(i)
		if normal.y > 0.3:
			if not was_grounded and not _grounded and _came.dot(-normal) > _HARD:
				_land(state.get_contact_collider_position(i), _came.dot(-normal))
			_grounded = true
			_carry = piece.carry() if piece is Treadmill else state.get_contact_collider_velocity_at_position(i)
		elif piece is Slab and absf(normal.y) < 0.3 and absf(normal.dot(piece.global_basis.y)) > 0.9:
			_press += maxf(0, state.get_contact_impulse(i).dot(normal)) / state.step
		if piece is Tube:
			_tube = piece
		elif piece and piece.has_method(&"struck_by"):
			piece.struck_by(self)
	if _grounded:
		_press = 0


func _land(at: Vector3, speed: float) -> void:
	_landing.global_position = at
	_landing.amount_ratio = clampf(speed / (3 * _HARD), 0.3, 1)
	_landing.restart()


# The piece a body belongs to: itself, the scene it is part of, or what made it.
static func _piece_of(body: Object) -> Node:
	var n := body as Node
	if n == null or n.scene_file_path:
		return n
	return n.owner if n.owner else n.get_parent()


# --- What pieces do to it ---

# Throws it off along `n` at `share` of the speed it came in with, never slower than `least`, measured against what hit it
# moving at `base`; its speed across `n` is kept. True if it did.
func throw(n: Vector3, base: Vector3, share: float, least: float) -> bool:
	var came := (_came - base).dot(n)
	if came >= 0:
		return false
	var left := (linear_velocity - base).dot(n)
	var want := maxf(least, -came * share)
	if left < want:
		linear_velocity += n * (want - left)
	return true


# Sends it `rise` up along `up` from what moves at `base`. True if that was not already its speed.
func launch(up: Vector3, base: Vector3, rise: float) -> bool:
	var speed := (linear_velocity - base).dot(up)
	var want := _launch_speed(rise)
	if speed >= want:
		return false
	linear_velocity += up * (want - speed)
	return want - speed > 1


# Brings its speed along `way` up toward `most`, by `by` at a time, measured against what does it moving at `base`. It
# rolls to match on what it is on, whose surface faces `up`, or the spin it came with would pull it aside.
func hurry(way: Vector3, up: Vector3, base: Vector3, most: float, by: float) -> void:
	linear_velocity += way * clampf(most - (linear_velocity - base).dot(way), 0, by)
	angular_velocity = up.cross(linear_velocity - base) / RADIUS


# Held at a place by something that moves: it goes there and nowhere else, step by step.
func hold(at: Vector3, moving: Vector3) -> void:
	linear_velocity = (moving + (at - global_position) * 14).limit_length(20)
	angular_velocity *= 0.96


# The upward speed that carries it `rise` up before it stops climbing, stepped and damped the way the engine does.
static func _launch_speed(rise: float) -> float:
	var step := 1.0 / Engine.physics_ticks_per_second
	var g := FEEL.gravity
	var c := maxf(FEEL.linear_damping, 1e-3)
	var keep := 1 - c * step
	var lo := 0.0
	var hi := 2 * sqrt(2 * g * rise) + 2 * c * rise + 1
	for i in 32:
		var v := (lo + hi) / 2
		if keep * v / c + g / c * step * log(1 + c * v / g) / log(keep) < rise:
			lo = v
		else:
			hi = v
	return hi


# --- The player's push ---

func _physics_process(delta: float) -> void:
	var way := Vector3(-sin(heading), 0, -cos(heading))
	var push := way * throttle * FEEL.throttle_force
	# The pull of the slope it is on, and the way the push heads along that slope.
	var slope := Vector3.ZERO
	var uphill := Vector3.ZERO
	var bore := _tube.heading_at(global_position) if _tube else Vector3.ZERO
	if bore:
		# Inside a tube the push runs along it: by how well it lines up where the tube is level, by the way from mouth to
		# mouth where it is steep.
		var chord := _tube.chord()
		var level := Vector2(bore.x, bore.z).length()
		push = bore * throttle * FEEL.throttle_force * (way.dot(bore) + (1 - level) * (way.x * chord.x + way.z * chord.y))
		slope = bore * (-FEEL.gravity * bore.y)
		uphill = push.normalized()
	else:
		_tube = null
		var down := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * _LOOK_DOWN, collision_mask, [get_rid()])
		var under := get_world_3d().direct_space_state.intersect_ray(down)
		if under and throttle and under.normal.y > 0.2 and under.normal.y < 0.999:
			slope = (Vector3.DOWN * FEEL.gravity).slide(under.normal)
			uphill = push.slide(under.normal).normalized()
	# Climb assist cancels a share of only the part of the slope's pull that works against the push.
	var against := slope.dot(uphill)
	if against < 0:
		push -= uphill * against * FEEL.climb_assist * absf(throttle)
	# The speed cap: the push never takes its level speed past it, but still turns it there.
	var rolling := Vector2(linear_velocity.x - _carry.x, linear_velocity.z - _carry.z)
	var pushed := rolling + Vector2(push.x, push.z) * delta
	var cap := maxf(FEEL.max_speed, rolling.length())
	if pushed.length() > cap:
		var kept := (pushed.limit_length(cap) - rolling) / delta
		push.x = kept.x
		push.z = kept.y
	# Damping slows it against the world, which would drag it back off what carries it: give that back.
	push += _carry * FEEL.linear_damping
	push.y += minf(FEEL.wall_grip * FEEL.gravity, _press)
	apply_central_force(push * mass)
	_came = linear_velocity
