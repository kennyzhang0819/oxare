class_name Hud
extends Control
# What is drawn over the game while playing: the clock, the lamps, a hint, the menu button, and the touch joystick.

signal menu_pressed

var _fade: Tween

@onready var _clock: Label = %Clock
@onready var _falls: Label = %Falls
@onready var _pips: Pips = %Pips
@onready var _hint: Label = %Hint


func _ready() -> void:
	%Menu.pressed.connect(menu_pressed.emit)


func show_run(time: float, falls: int) -> void:
	_clock.text = Settings.time_text(time)
	_falls.visible = falls > 0
	_falls.text = "%d fall%s" % [falls, "" if falls == 1 else "s"]


func show_lamps(lit: int, total: int) -> void:
	_pips.total = total
	_pips.lit = lit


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
