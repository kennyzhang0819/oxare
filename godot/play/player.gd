class_name Player
extends Node
# The player's hands on the ball. The throttle rolls it the way the camera looks; steering, the mouse, or a finger dragged
# off the joystick turns the camera.

# Another window has come to the front.
signal called_away

@export var ball: Ball
@export var camera: ChaseCamera

var _dragging := false


func _ready() -> void:
	ball.boosted.connect(camera.follow)


func _exit_tree() -> void:
	let_go()


# Takes the mouse for the game, if the player has that on.
func take_hold() -> void:
	if Settings.hold_mouse and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func let_go() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_dragging = false


func _physics_process(delta: float) -> void:
	camera.turn(Input.get_axis(&"steer_right", &"steer_left") * Settings.turn_speed * delta)
	ball.heading = camera.heading
	ball.throttle = Input.get_axis(&"roll_back", &"roll_forward")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_swing(event.screen_relative)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton:
		_dragging = event.pressed
		if event.pressed:
			take_hold()
	elif event is InputEventMouseMotion and (_dragging or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		_swing(event.screen_relative)


func _swing(by: Vector2) -> void:
	camera.swing(-by.x / DisplayServer.screen_get_scale() * Settings.mouse_speed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		called_away.emit()
