class_name SettingSwitch
extends CheckButton
# A switch for one of the player's settings, named by `setting`.

@export var setting := &""


func _ready() -> void:
	set_pressed_no_signal(Settings.get(setting))
	toggled.connect(func(on: bool) -> void: Settings.put(setting, on))
