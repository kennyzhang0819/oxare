class_name PauseMenu
extends Control
# The menu the game stops for.

signal resumed
signal again
signal left

@onready var _main: Control = %Main
@onready var _options: Control = %OptionsPage


func _ready() -> void:
	%Resume.pressed.connect(resumed.emit)
	%Again.pressed.connect(again.emit)
	%Levels.pressed.connect(left.emit)
	%Options.pressed.connect(_show_options.bind(true))
	%Back.pressed.connect(_show_options.bind(false))
	visibility_changed.connect(func() -> void:
		if visible:
			_show_options(false))


# Along the bottom, but for a touch screen that has none.
func list_keys(keys: Dictionary[String, String]) -> void:
	%Keys.text = "\n".join(keys.keys())
	%What.text = "\n".join(keys.values())
	%KeyList.visible = not DisplayServer.is_touchscreen_available()


func _show_options(on: bool) -> void:
	_options.visible = on
	_main.visible = not on
	(%Back if on else %Resume).grab_focus(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _options.visible:
			_show_options(false)
		else:
			resumed.emit()
