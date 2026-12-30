class_name MaxWidth
extends Container
# Centres its child and stops it growing wider than `limit`.

var limit: float


func _init(widest: float, child: Control) -> void:
	limit = widest
	add_child(child)


func _get_minimum_size() -> Vector2:
	return Vector2(0, (get_child(0) as Control).get_combined_minimum_size().y) if get_child_count() else Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN and get_child_count():
		var w := minf(size.x, limit)
		fit_child_in_rect(get_child(0), Rect2((size.x - w) / 2, 0, w, size.y))
