class_name PillarParts
# The square strut a Support and a Gate's legs are made of, stood up about its own axis with x across it.

const WIDTH := 0.8
const DEPTH := 0.7
const BEVEL := 0.07


# Front and back, a black channel with a line of light in it, up the straight of the stem between `foot` and `top`.
static func draw_trim(m: Model, foot: float, top: float) -> void:
	var y0 := foot + 0.25
	var y1 := top - 0.35
	if y1 - y0 < 0.4:
		return
	for yaw: float in [0.0, PI]:
		var b := Basis(Vector3.UP, yaw)
		Machined.channel(m, 0.2, y1 - y0, Transform3D(b, b * Vector3(0, 0, DEPTH / 2 + Paint.OFF / 2) + Vector3(0, (y0 + y1) / 2, 0)))
