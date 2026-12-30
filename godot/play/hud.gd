class_name Hud
extends Control
# What is drawn over the game while playing: the clock, the menu button, and the touch joystick.

signal menu_pressed

@onready var _clock: Label = %Clock
@onready var _falls: Label = %Falls


func _ready() -> void:
	%Menu.pressed.connect(menu_pressed.emit)


func show_run(time: float, falls: int) -> void:
	_clock.text = Settings.time_text(time)
	_falls.visible = falls > 0
	_falls.text = "%d fall%s" % [falls, "" if falls == 1 else "s"]
