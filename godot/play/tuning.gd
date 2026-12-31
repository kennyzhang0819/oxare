class_name TuningPanel
extends PanelContainer
# Turns the dials of who is played (ball/feel.tres or hero/moves.tres) while the game runs. Debug builds only; T opens it.
# Built from the dials themselves, so a new one shows up by itself.

@export var dials: Resource = preload("res://ball/feel.tres")

@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	%Save.visible = OS.has_feature("editor")
	%Save.pressed.connect(func() -> void: ResourceSaver.save(dials))
	%Reset.pressed.connect(_reset)
	_fill()


func _fill() -> void:
	for row in _rows.get_children():
		row.free()
	for p in _dials():
		var range_of: PackedStringArray = p.hint_string.split(",")
		var name_label := Label.new()
		name_label.text = p.name.capitalize()
		name_label.theme_type_variation = &"Dim"
		name_label.size_flags_horizontal = SIZE_EXPAND_FILL
		var value := Label.new()
		value.theme_type_variation = &"Mono"
		var line := HBoxContainer.new()
		line.add_child(name_label)
		line.add_child(value)
		var slider := HSlider.new()
		slider.min_value = float(range_of[0])
		slider.max_value = float(range_of[1])
		slider.step = float(range_of[2])
		slider.value = dials.get(p.name)
		value.text = String.num(slider.value, 2)
		slider.value_changed.connect(func(v: float) -> void:
			dials.set(p.name, v)
			dials.emit_changed()
			value.text = String.num(v, 2))
		_rows.add_child(line)
		_rows.add_child(slider)


func _dials() -> Array[Dictionary]:
	return dials.get_property_list().filter(func(p: Dictionary) -> bool: return p.hint == PROPERTY_HINT_RANGE)


# Back to what is saved.
func _reset() -> void:
	var saved := ResourceLoader.load(dials.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	for p in _dials():
		dials.set(p.name, saved.get(p.name))
	dials.emit_changed()
	_fill()
