class_name PieceNode
extends Node3D
# A drawn piece of a level: its fixed part, and the parts the physics poses.

var index: int
var piece: Dictionary
# What it was drawn from, so an unchanged piece is not drawn again.
var key: String
# Posed by the physics, in its order: a bridge's planks, a gate's links and then its cube, else the one moving part.
var parts: Array[Node3D] = []
# A treadmill's rods and their radius.
var rods: Array[Node3D] = []
var rod_r := 1.0
# The platform's own mesh, for the editor to paint red.
var platform: MeshInstance3D


# Adds a part standing at `at` in the piece's own frame until the physics moves it.
func part(at: Transform3D, made: Array[ArrayMesh]) -> Node3D:
	var n := Node3D.new()
	n.transform = at
	Model.hang(n, made)
	add_child(n)
	parts.append(n)
	return n


# Turns every rod for its top having run `travel` along the belt.
func turn_rods(travel: float) -> void:
	for r in rods:
		r.rotation.x = -(r.position.z + travel) / rod_r
