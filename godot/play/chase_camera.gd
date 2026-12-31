class_name ChaseCamera
extends Camera3D
# The player's eye, fixed above and behind the ball so that it rides low in the view. The throttle pushes the ball the
# way this looks.

@export var ball: Ball

# How fast it swings round after a ball that is shot aside, and past what angle it leaves that to the player.
const _SWING := 8.0
const _BACK := deg_to_rad(135)
# How much wider it sees at speed, by how far past what the ball rolls at by itself, and how fast it opens up.
const _WIDE := 9.0
const _FULL := 8.0
const _OPENS := 5.0

# The way it looks: radians about the upright, 0 toward -z. And the way it did before the latest step.
var heading := 0.0
var _was := 0.0
# How far it still has to swing round.
var _due := 0.0

@onready var _usual := fov


func look(to: float) -> void:
	heading = to
	_was = to
	_due = 0


# Turns it at once, by the mouse.
func swing(by: float) -> void:
	heading += by
	_was += by


# Turns it over a physics step, by steering: drawn in between like everything that steps.
func turn(by: float) -> void:
	var more := _due * minf(_SWING * get_physics_process_delta_time(), 1)
	_due -= more
	_was = heading
	heading += by + more


# Has it swing round to look the way the ball was shot.
func follow(way: Vector3) -> void:
	var by := angle_difference(heading, atan2(-way.x, -way.z))
	_due = by if absf(by) < _BACK else 0.0


func _process(delta: float) -> void:
	var past := (ball.linear_velocity.length() - Ball.FEEL.max_speed) / _FULL
	fov = lerpf(fov, _usual + _WIDE * clampf(past, 0, 1), minf(_OPENS * delta, 1))
	var yaw := lerpf(_was, heading, Engine.get_physics_interpolation_fraction())
	var at := ball.get_global_transform_interpolated().origin
	var back := Settings.camera_distance
	global_position = at + Vector3(sin(yaw) * back, Settings.camera_height, cos(yaw) * back)
	# Pitched so the bottom edge of the view falls `cam_ball_gap` balls below the ball.
	var bottom := at.y - Ball.RADIUS * (1 + 2 * Ball.FEEL.cam_ball_gap)
	var pitch := atan2(bottom - global_position.y, back) + deg_to_rad(fov / 2)
	global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
