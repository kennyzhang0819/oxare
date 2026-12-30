class_name GlassSlider
extends Control
# A slider in the menus' glass and navy. Drag it, or with it focused use the arrow, page and home and end keys.

signal changed(value: float)

const D := 20.0

var low: float
var high: float
var step: float
# A notch on the track, for the default; NAN for none.
var mark := NAN
var value: float
# What the track is drawn in: see-through white by default, for glass.
var track_color := Color(1, 1, 1, 0.32)

var _dragging := false
var _over := false


func _init(from: float, to: float, by: float, at: float, notch := NAN) -> void:
	low = from
	high = to
	step = by
	mark = notch
	value = _snap(at)
	custom_minimum_size = Vector2(60, 28)
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _hover(on: bool) -> void:
	_over = on
	queue_redraw()


func _snap(v: float) -> float:
	return snappedf(clampf(low + roundf((v - low) / step) * step, low, high), 1e-6)


# Moves it without telling anyone.
func show_value(v: float) -> void:
	value = _snap(v)
	queue_redraw()


func _enter(v: float) -> void:
	var before := value
	show_value(v)
	if value != before:
		changed.emit(value)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			grab_focus()
			_enter(_value_at(event.position.x))
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_enter(_value_at(event.position.x))
		accept_event()
	elif event is InputEventKey and event.pressed:
		var big := maxf(step, (high - low) / 10)
		match event.keycode:
			KEY_LEFT, KEY_DOWN: _enter(value - step)
			KEY_RIGHT, KEY_UP: _enter(value + step)
			KEY_PAGEDOWN: _enter(value - big)
			KEY_PAGEUP: _enter(value + big)
			KEY_HOME: _enter(low)
			KEY_END: _enter(high)
			_: return
		accept_event()


# The thumb's centre runs from half its size in at one end to half its size in at the other.
func _value_at(x: float) -> float:
	return low + clampf((x - D / 2) / maxf(1, size.x - D), 0, 1) * (high - low)


func _x_of(v: float) -> float:
	return D / 2 + (v - low) / (high - low) * (size.x - D)


func _draw() -> void:
	var y := size.y / 2
	var track := Ui.box(track_color, 6)
	track.border_color = Ui.GLASS_EDGE
	track.set_border_width_all(1)
	track.border_width_top = 2
	draw_style_box(track, Rect2(0, y - 6, size.x, 12))
	var fill := Ui.box(Color(Ui.INK, 0.82), 5)
	draw_style_box(fill, Rect2(1, y - 4, maxf(10, _x_of(value) - 1), 9))
	if not is_nan(mark):
		draw_rect(Rect2(_x_of(mark) - 1, y - 9, 2, 18), Color(Ui.INK, 0.3))
	var r := D / 2 * (1.12 if _dragging else 1.0)
	draw_thumb(self, Vector2(_x_of(value), y - (1 if _over and not _dragging else 0)), r, _over or _dragging, has_focus())


# The round thumb a slider and a switch share.
static func draw_thumb(on: Control, at: Vector2, r: float, lit: bool, focused := false) -> void:
	var s := Ui.box(Color("f1f6fb") if lit else Color("e4edf6"), r)
	s.border_color = Color.WHITE
	s.set_border_width_all(2)
	s.border_width_top = 3
	s.corner_detail = 12
	s.shadow_color = Color(Ui.INK, 0.2)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	on.draw_style_box(s, Rect2(at - Vector2(r, r), Vector2(2 * r, 2 * r)))
	if focused:
		on.draw_arc(at, r + 2, 0, TAU, 32, Color(Ui.INK, 0.82), 2, true)
