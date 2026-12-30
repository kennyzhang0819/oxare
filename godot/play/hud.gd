class_name Hud
extends Control
# What is drawn over the game while playing: the clock, the menu button, the touch joystick, and the odd word.

signal menu_pressed

@onready var _clock: Label = %Clock
@onready var _falls: Label = %Falls
@onready var _word: Label = %Word

var _saying: Tween


func _ready() -> void:
	%Menu.pressed.connect(menu_pressed.emit)


func show_run(time: float, falls: int) -> void:
	_clock.text = Settings.time_text(time)
	_falls.visible = falls > 0
	_falls.text = "%d fall%s" % [falls, "" if falls == 1 else "s"]


# Shows a word for a moment.
func tell(text: String) -> void:
	_word.text = text
	if _saying:
		_saying.kill()
	_saying = create_tween()
	_saying.tween_property(_word, "modulate:a", 1.0, 0.1)
	_saying.tween_property(_word, "modulate:a", 0.0, 0.5).set_delay(1.2)
