class_name Tile
extends PanelContainer
# A glass tile that can be pressed whole: a level's card or row.

signal pressed

var _normal: StyleBox
var _over: StyleBox


func _init(normal: StyleBox, over: StyleBox, press: bool) -> void:
	_normal = normal
	_over = over
	material = Ui.glass()
	add_theme_stylebox_override("panel", _normal)
	mouse_entered.connect(_light)
	mouse_exited.connect(_light)
	if press:
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)


# The mouse over a button inside is still over the tile.
func _light() -> void:
	add_theme_stylebox_override("panel", _over if Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()) else _normal)


func _gui_input(event: InputEvent) -> void:
	if focus_mode == FOCUS_NONE:
		return
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and Rect2(Vector2.ZERO, size).has_point(event.position)
	if clicked or event.is_action_pressed("ui_accept"):
		accept_event()
		pressed.emit()


func _draw() -> void:
	if has_focus(true):
		draw_style_box(Ui.focus_ring(12), Rect2(Vector2.ZERO, size))
