@tool
class_name Pillar
extends AnimatableBody3D
# A slatted column with a domed cap and a glowing ring round its foot.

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
	m.put(Surf.tube_side(RADIUS, top, 64), Paint.PILLAR, Vector3(0, top / 2, 0))
	m.put(Surf.cylinder(COLLAR_R, COLLAR_H, 64), Paint.WHITE, Vector3(0, top + COLLAR_H / 2, 0))
	m.put(Surf.ball(COLLAR_R, 32, 12, true, (CAP - COLLAR_H) / COLLAR_R), Paint.WHITE, Vector3(0, top + COLLAR_H, 0))
	m.put(Surf.cylinder(RING_R, RING_H, 64), Paint.GLOW_CYAN, Vector3(0, RING_H / 2, 0))
