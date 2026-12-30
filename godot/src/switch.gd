class_name GlassSwitch
extends BaseButton
# An on/off switch in the slider's glass and navy.

var _slide := 0.0


func _init(on: bool, on_change: Callable) -> void:
	toggle_mode = true
	button_pressed = on
	_slide = 1.0 if on else 0.0
	custom_minimum_size = Vector2(44, 24)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	toggled.connect(func(v: bool) -> void:
		create_tween().tween_method(_move, _slide, 1.0 if v else 0.0, 0.15)
		on_change.call(v))
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(queue_redraw)


func _move(v: float) -> void:
	_slide = v
	queue_redraw()


func _draw() -> void:
	var over := is_hovered()
	var track := Ui.box(Color(1, 1, 1, 0.5 if over else 0.32).lerp(Color(Ui.INK, 0.95 if over else 0.82), _slide), 12)
	track.border_color = Ui.GLASS_EDGE.lerp(Color("78dcff", 0.5), _slide)
	track.set_border_width_all(1)
	track.border_width_top = 2
	draw_style_box(track, Rect2(0, 0, 44, 24))
	GlassSlider.draw_thumb(self, Vector2(12 + 20 * _slide, 12.5), 10, over, has_focus())
