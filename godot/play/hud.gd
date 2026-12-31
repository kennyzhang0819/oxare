class_name Hud
extends Control
# What is drawn over the game while playing: the clock, the stars, a hint, the menu button, and the touch joystick.

signal menu_pressed

var _fade: Tween

@onready var _clock: Label = %Clock
@onready var _falls: Label = %Falls
@onready var _pips: Pips = %Pips
@onready var _hint: Label = %Hint


func _ready() -> void:
	%Menu.pressed.connect(menu_pressed.emit)


# On foot there is no clock and no falling: what the hands can do is told along the bottom instead. On a touch screen that
# is also where to press.
func go_on_foot() -> void:
	$Run.visible = false
	%Keys.visible = true
	%Jump.visible = DisplayServer.is_touchscreen_available()
	var stick: VirtualJoystick = $Stick
	stick.action_left = &"move_left"
	stick.action_right = &"move_right"
	stick.action_up = &"move_forward"
	stick.action_down = &"move_back"
	for key: Array in [[%Jump, &"jump"], [%Use, &"use"], [%Echo, &"echo"]]:
		key[0].button_down.connect(_act.bind(key[1], true))
		key[0].button_up.connect(_act.bind(key[1], false))


func _act(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


# Nothing, for what cannot be done now.
func show_hands(use: String, echo: String) -> void:
	%Use.visible = use != ""
	%Use.text = "E   " + use
	%Echo.visible = echo != ""
	%Echo.text = "Q   " + echo


func show_run(time: float, falls: int) -> void:
	_clock.text = Settings.time_text(time)
	_falls.visible = falls > 0
	_falls.text = "%d fall%s" % [falls, "" if falls == 1 else "s"]


func show_stars(got: int, total: int) -> void:
	_pips.total = total
	_pips.got = got


# For a while.
func show_hint(text: String) -> void:
	if _fade:
		_fade.kill()
	_hint.text = text
	_hint.modulate.a = 0
	if text:
		_fade = create_tween()
		_fade.tween_property(_hint, ^"modulate:a", 1.0, 0.6).set_delay(0.4)
		_fade.tween_property(_hint, ^"modulate:a", 0.0, 1.2).set_delay(6)
