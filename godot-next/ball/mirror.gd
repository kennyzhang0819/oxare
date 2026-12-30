extends ReflectionProbe
# What the ball mirrors: the level as seen from inside it. It is drawn a side a frame, or on Ultra all six each frame.

@onready var _ball: Ball = get_parent()


func _ready() -> void:
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = Settings.quality > Quality.LOW
	update_mode = UPDATE_ALWAYS if Settings.quality == Quality.ULTRA else UPDATE_ONCE


func _process(_delta: float) -> void:
	global_position = _ball.get_global_transform_interpolated().origin
