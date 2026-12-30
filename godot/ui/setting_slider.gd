class_name SettingSlider
extends VBoxContainer
# A slider for one of the player's settings, named by `setting`.

@export var setting := &""
@export var text := ""
@export var low := 0.0
@export var high := 1.0
@export var step := 0.1
## Shows the value as a share of this, its usual value, instead of as it is.
@export var usual := 0.0

@onready var _slider: HSlider = $Slider
@onready var _value: Label = $Line/Value


func _ready() -> void:
	$Line/Text.text = text
	_slider.accessibility_name = text
	_slider.min_value = low
	_slider.max_value = high
	_slider.step = step
	_slider.set_value_no_signal(Settings.get(setting))
	_slider.value_changed.connect(func(v: float) -> void:
		Settings.put(setting, v)
		_show())
	_show()


func _show() -> void:
	var v: float = Settings.get(setting)
	_value.text = "%d%%" % roundi(v / usual * 100) if usual else String.num(v, 2)
