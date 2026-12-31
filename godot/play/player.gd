class_name Player
extends Hands
# The hands on the ball. The throttle rolls it the way the camera looks; steering turns the camera.

@export var ball: Ball
@export var camera: ChaseCamera


func _ready() -> void:
	ball.boosted.connect(camera.follow)


func _physics_process(delta: float) -> void:
	camera.turn(Input.get_axis(&"steer_right", &"steer_left") * Settings.turn_speed * delta)
	ball.heading = camera.heading
	ball.throttle = Input.get_axis(&"roll_back", &"roll_forward")


func keys() -> Dictionary[String, String]:
	return {"WASD": "roll and steer", "Mouse": "look", "R": "back to the last star"}


func _look(by: Vector2) -> void:
	camera.swing(by.x)
