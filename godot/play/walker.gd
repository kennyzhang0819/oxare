class_name Walker
extends Hands
# The hands on the hero: it goes where the stick or the keys point as the camera sees it, and the view comes round a little
# to where it goes.

# How much faster than steering a ball the right stick turns the view.
const _STICK := 1.5

@export var hero: Hero
@export var camera: Orbit
# Whether an echo can be left here.
var echoes := true


func _physics_process(delta: float) -> void:
	var to := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var gaze := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") * _STICK * Settings.turn_speed
	camera.turn(-(gaze.x + to.x * Hero.MOVES.view_follows) * delta, gaze.y * 0.6 * delta)
	hero.way = Basis(Vector3.UP, camera.heading) * Vector3(to.x, 0, to.y)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"jump"):
		hero.jump()
	elif event.is_action_released(&"jump"):
		hero.end_jump()
	elif event.is_action_pressed(&"use"):
		hero.use()
	elif event.is_action_pressed(&"echo") and echoes:
		hero.echo()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		camera.zoom(0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 0.9)
	else:
		super(event)
		return
	get_viewport().set_input_as_handled()


func keys() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {"WASD": "run", "Mouse": "look", "Space": "jump", "E": "pick up, put down", "Q": "leave an echo, go back to it", "R": "back to the start"}
	if not echoes:
		out.erase("Q")
	return out


func _look(by: Vector2) -> void:
	camera.turn(by.x, -by.y)
