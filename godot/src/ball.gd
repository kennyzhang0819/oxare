class_name Ball
extends Node3D
# The player's ball: lacquered metal mirroring what is round it, through a probe that rides along without turning.

# A drawing layer of its own, so the probe can leave the ball out of its own reflection and light nothing else.
const LAYER := 2

var skin := MeshInstance3D.new()
var probe := ReflectionProbe.new()


func _init() -> void:
	var m := Model.new()
	m.add(Shapes.ball(Level.BALL_RADIUS), &"ball")
	skin.mesh = m.meshes()[0]
	skin.layers = LAYER
	add_child(skin)
	probe.update_mode = ReflectionProbe.UPDATE_ALWAYS
	probe.size = Vector3.ONE * 4
	probe.max_distance = 400
	probe.intensity = 1.2
	probe.cull_mask = ~LAYER & 0xFFFFF
	probe.reflection_mask = LAYER
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(probe)


func pose(at: Transform3D) -> void:
	position = at.origin
	skin.basis = at.basis
