class_name PillarParts
# The strut a Support and a Gate's arches are made of, x across it: two thin blades side by side with light between them.

const WIDTH := 0.8
const DEPTH := 0.7
const _BLADE := 0.16


# An outline in y (as y) and z (as x), cut twice from plate.
static func pair(m: Model, outline: PackedVector2Array, at := Transform3D.IDENTITY) -> void:
	var blade := Machined.blade(outline, _BLADE)
	for x: float in [-1.0, 1.0]:
		m.add(blade, Paint.IRON, at * Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x * (WIDTH - _BLADE) / 2, 0, 0)))
