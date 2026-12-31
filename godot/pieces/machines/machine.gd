@tool
@abstract
class_name Machine
extends Node3D
# Something that runs on light. It runs as far as the weakest of the wires that feed it.

var power := 0.0
var _feeds := {}


# A Wire that ends here says how much it carries, first as the level opens and then whenever that changes.
func feed(by: Object, level: float) -> void:
	_feeds[by] = level
	power = _feeds.values().min()


# `now` brought toward its power, taking `seconds` for all of the way.
func _toward(now: float, seconds: float, delta: float) -> float:
	return move_toward(now, power, delta / maxf(seconds, 0.01))
