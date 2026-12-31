class_name Pips
extends Control
# A star for each one in the level, filled as it is collected.

const _R := 9.0
const _WAIST := 3.0
const _APART := 28.0
const _ROUND := Vector2(16, 9)

var total := 0:
	set(v):
		total = v
		visible = total > 0
		custom_minimum_size = Vector2(_APART * (total - 1) + 2 * _R, 2 * _R) + 2 * _ROUND
var got := 0:
	set(v):
		if v > got:
			create_tween().tween_method(_swell, 1.0, 0.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		got = v
		queue_redraw()

# How much the last one collected is swollen.
var _pop := 0.0


func _swell(share: float) -> void:
	_pop = share
	queue_redraw()


func _draw() -> void:
	var paint := get_theme_color(&"font_color", &"Label")
	draw_style_box(get_theme_stylebox(&"normal", &"Hint"), Rect2(Vector2.ZERO, size))
	for k in total:
		var at := Vector2(_ROUND.x + _R + k * _APART, size.y / 2)
		if k < got:
			var pop := _pop if k == got - 1 else 0.0
			draw_circle(at, _R + 12 * pop, Color(paint, 0.35 * pop), true, -1, true)
			var full := _star(at, 1 + 0.6 * pop)
			draw_colored_polygon(full, paint)
			draw_polyline(full + full.slice(0, 1), paint, 1, true)
		else:
			var edge := _star(at, 0.9)
			draw_polyline(edge + edge.slice(0, 1), Color(paint, 0.7), 1.5, true)


static func _star(at: Vector2, big: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		out.push_back(at + Vector2.UP.rotated(i * TAU / 8) * (_WAIST if i % 2 else _R) * big)
	return out
