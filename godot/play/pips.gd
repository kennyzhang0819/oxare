class_name Pips
extends Control
# A dot for each lamp in the level, filled as it is lit.

const _R := 5.0
const _APART := 20.0

var total := 0:
	set(v):
		total = v
		visible = total > 0
		custom_minimum_size = Vector2(_APART * total, 2 * _R + 4)
var lit := 0:
	set(v):
		lit = v
		queue_redraw()


func _draw() -> void:
	var paint := get_theme_color(&"font_color", &"Label")
	for k in total:
		var at := Vector2(_R + 1 + k * _APART, size.y / 2)
		if k < lit:
			draw_circle(at, _R, paint, true, -1, true)
		else:
			draw_circle(at, _R - 0.75, Color(paint, 0.55), false, 1.5, true)
