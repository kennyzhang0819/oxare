class_name NumField
extends LineEdit
# A number to type in, or step with the up and down keys. Tells of a change once it is entered or left.

signal changed(value: float)

var value: float
var step: float
var low := -INF
var high := INF


func _init(v: float, by: float, width := 72.0) -> void:
	value = v
	step = by
	text = Levels.num(v)
	custom_minimum_size.x = width
	select_all_on_focus = true
	text_submitted.connect(func(_t: String) -> void: _enter())
	focus_exited.connect(_enter)


func _enter() -> void:
	var v := clampf(text.to_float(), low, high) if text.is_valid_float() else value
	text = Levels.num(v)
	if v != value:
		value = v
		changed.emit(v)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode in [KEY_UP, KEY_DOWN]:
		text = Levels.num(EditorLevel.step(text.to_float() if text.is_valid_float() else value, 1 if event.keycode == KEY_UP else -1, step, 1))
		_enter()
		accept_event()
