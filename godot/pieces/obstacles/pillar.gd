@tool
class_name Pillar
extends AnimatableBody3D
# An iron post on a black foot, its shallow steel dome cut off it by a ring of light.

const RADIUS := 0.6
const HEIGHT := 2.6
const CAP := 0.3
const COLLAR_R := RADIUS + 0.05
const COLLAR_H := 0.12
const RING_R := RADIUS + 0.04
const RING_H := 0.12


func _ready() -> void:
	Made.mesh(self, Model.shared("pillar", _draw))
	var dome := PackedVector3Array()
	var rise := CAP - COLLAR_H
	for j in 7:
		var a := (j / 6.0) * (PI / 2)
		for k in 32:
			dome.push_back(Vector3(COLLAR_R * sin(a) * sin(k * TAU / 32), HEIGHT - rise + rise * cos(a), COLLAR_R * sin(a) * cos(k * TAU / 32)))
	Made.shape(self, Made.hull(dome))


static func _draw(m: Model) -> void:
	var top := HEIGHT - CAP
	m.add(Surf.drum(RING_R, 0, RING_H, 0.03, 64), Paint.BLACK)
	m.add(Surf.drum(RADIUS, RING_H - 0.03, top - 0.11, 0.05, 64), Paint.IRON)
	Machined.round_cut(m, RADIUS, 0.24, Vector3(0, top - 0.055, 0))
	m.add(Surf.drum(COLLAR_R, top, top + COLLAR_H, 0.04, 64), Paint.STEEL)
	m.put(Surf.ball(COLLAR_R - 0.02, 48, 12, true, (CAP - COLLAR_H) / COLLAR_R), Paint.STEEL, Vector3(0, top + COLLAR_H, 0))
