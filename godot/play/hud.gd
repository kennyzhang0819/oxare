class_name Hud
extends Control
# What is drawn over the game while playing: the clock, the stars, the level's name as it opens, the menu button, and the touch joystick.

signal menu_pressed

var _fade: Tween

@onready var _clock: Label = %Clock
@onready var _falls: Label = %Falls
@onready var _pips: Pips = %Pips
@onready var _title: Label = %Title


func _ready() -> void:
	%Menu.pressed.connect(menu_pressed.emit)


# On foot there is no clock and no falling. A touch screen gets a button to jump.
func go_on_foot() -> void:
	$Run.visible = false
	%Jump.visible = DisplayServer.is_touchscreen_available()
	var stick: VirtualJoystick = $Stick
	stick.action_left = &"move_left"
	stick.action_right = &"move_right"
	stick.action_up = &"move_forward"
	stick.action_down = &"move_back"
	%Jump.button_down.connect(_act.bind(&"jump", true))
	%Jump.button_up.connect(_act.bind(&"jump", false))


func _act(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func show_run(time: float, falls: int) -> void:
	_clock.text = Settings.time_text(time)
	_falls.visible = falls > 0
	_falls.text = "%d fall%s" % [falls, "" if falls == 1 else "s"]


func show_stars(got: int, total: int) -> void:
	_pips.total = total
	_pips.got = got


# For a while.
func show_title(text: String) -> void:
	if _fade:
		_fade.kill()
	_title.text = text
	_title.modulate.a = 0
	if text:
		_fade = create_tween()
		_fade.tween_property(_title, ^"modulate:a", 1.0, 0.6).set_delay(0.4)
		_fade.tween_property(_title, ^"modulate:a", 0.0, 1.2).set_delay(6)
