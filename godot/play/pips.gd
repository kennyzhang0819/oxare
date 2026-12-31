class_name Pips
extends Control
# A dot for each lamp in the level, filled as it is lit.

const _R := 7.0
const _APART := 28.0
const _ROUND := Vector2(16, 11)

var total := 0:
	set(v):
		total = v
		visible = total > 0
		custom_minimum_size = Vector2(_APART * (total - 1) + 2 * _R, 2 * _R) + 2 * _ROUND
var lit := 0:
	set(v):
		if v > lit:
			create_tween().tween_method(_swell, 1.0, 0.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		lit = v
		queue_redraw()

# How much the last one lit is swollen.
var _pop := 0.0


func _swell(share: float) -> void:
	_pop = share
	queue_redraw()


func _draw() -> void:
	var paint := get_theme_color(&"font_color", &"Label")
	draw_style_box(get_theme_stylebox(&"normal", &"Hint"), Rect2(Vector2.ZERO, size))
	for k in total:
		var at := Vector2(_ROUND.x + _R + k * _APART, size.y / 2)
		if k < lit:
			var pop := _pop if k == lit - 1 else 0.0
			draw_circle(at, _R + 9 * pop, Color(paint, 0.3 * pop), true, -1, true)
			draw_circle(at, _R + 3 * pop, paint, true, -1, true)
		else:
			draw_circle(at, _R - 1, Color(paint, 0.7), false, 2, true)
