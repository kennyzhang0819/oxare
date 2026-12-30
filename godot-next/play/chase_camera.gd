class_name ChaseCamera
extends Camera3D
# The player's eye, fixed above and behind the ball so that it rides low in the view. The throttle pushes the ball the
# way this looks.

@export var ball: Ball

# The way it looks: radians about the upright, 0 toward -z. And the way it did before the latest step.
var heading := 0.0
var _was := 0.0


func look(to: float) -> void:
	heading = to
	_was = to


# Turns it at once, by the mouse.
func swing(by: float) -> void:
	heading += by
	_was += by


# Turns it over a physics step, by steering: drawn in between like everything that steps.
func turn(by: float) -> void:
	_was = heading
	heading += by


func _process(_delta: float) -> void:
	var yaw := lerpf(_was, heading, Engine.get_physics_interpolation_fraction())
	var at := ball.get_global_transform_interpolated().origin
	var back := Settings.camera_distance
	global_position = at + Vector3(sin(yaw) * back, Settings.camera_height, cos(yaw) * back)
	# Pitched so the bottom edge of the view falls `cam_ball_gap` balls below the ball.
	var bottom := at.y - Ball.RADIUS * (1 + 2 * Ball.FEEL.cam_ball_gap)
	var pitch := atan2(bottom - global_position.y, back) + deg_to_rad(fov / 2)
	global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
