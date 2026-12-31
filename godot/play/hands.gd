@abstract
class_name Hands
extends Node
# The player's hands: they hold the mouse while playing, and turn the view with it, or with a finger dragged over the
# screen. What the keys do is up to who is played: Player for the ball, Walker on foot.

# Another window has come to the front.
signal called_away

var _dragging := false


func _exit_tree() -> void:
	let_go()


# Takes the mouse for the game, if the player has that on.
func take_hold() -> void:
	if Settings.hold_mouse and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func let_go() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_swung(event.screen_relative)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		_dragging = event.pressed
		if event.pressed:
			take_hold()
	elif event is InputEventMouseMotion and (_dragging or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		_swung(event.screen_relative)


func _swung(by: Vector2) -> void:
	_look(-by / DisplayServer.screen_get_scale() * Settings.mouse_speed)


# The keys to tell the player of, each with what it does.
@abstract func keys() -> Dictionary[String, String]


# Turns the view: `by` in radians, to the left and up.
@abstract func _look(by: Vector2) -> void


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		called_away.emit()
