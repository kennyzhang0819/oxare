class_name Stage
extends Node3D
# A level as it is drawn: a node per piece, posed from the sim every frame in play.

var level: Dictionary
var editor := false
var pieces: Array[PieceNode] = []


# Draws `on_level`, keeping the node of every piece that has not changed since the last call.
func show_level(on_level: Dictionary, in_editor := false) -> void:
	level = on_level
	editor = in_editor
	var pool := {}
	for n in pieces:
		if not pool.has(n.key):
			pool[n.key] = []
		pool[n.key].append(n)
	pieces.clear()
	for i in level.pieces.size():
		var p: Dictionary = level.pieces[i]
		var key := _key(p)
		var was: Array = pool.get(key, [])
		var node: PieceNode = was.pop_back() if key != "" and not was.is_empty() else null
		if node == null:
			node = PieceNode.new()
			node.key = key
			Pieces.draw(node, p, level, editor)
			add_child(node)
		node.index = i
		node.piece = p
		pieces.append(node)
	for k: String in pool:
		for n: PieceNode in pool[k]:
			n.queue_free()


# A piece is drawn again when it or anything else it is drawn from changes: a platform's holes. Rails follow the
# platforms round them, so they always are.
func _key(p: Dictionary) -> String:
	if p.type == "rails":
		return ""
	var holes: Variant = null
	if p.type == "slab":
		holes = Level.hole_cuts(level, p) if Level.is_tilted(p) else Level.holes_on(level, p)
	return "%s%s" % [p, holes]


# The box round everything drawn under `of`, in the frame of whatever holds its topmost 3D node.
static func bounds(of: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m: MeshInstance3D in of.find_children("*", "MeshInstance3D", true, false):
		var at := m.transform
		var up := m.get_parent()
		while up is Node3D:
			at = up.transform * at
			up = up.get_parent()
		var box := at * m.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


# --- Play ---

# Poses everything the physics moves `f` of the way from the step before last to the last one.
func pose(sim: Sim, f: float) -> void:
	var late := Sim.STEP * (1 - f)
	for m in sim.movers:
		pieces[m.index].position = m.route.at(sim.time - late)
	for i: int in sim.riders:
		var n := pieces[i]
		# A loose prop is placed by its own body below.
		if not n.piece.type in ["crate", "barrel", "cube"]:
			n.position = Level.origin_of(n.piece) + sim.riders[i].route.shift(sim.time - late)
	for c in sim.crates:
		pieces[c.index].transform = c.was.interpolate_with(c.at, f)
	for p in sim.planks:
		pieces[p.index].parts[0].global_transform = p.was.interpolate_with(p.at, f)
	for i: int in sim.bridges:
		var parts := pieces[i].parts
		for k in parts.size():
			var p: Sim.Part = sim.bridges[i][k]
			parts[k].global_transform = p.was.interpolate_with(p.at, f)
	for i: int in sim.spinners:
		pieces[i].parts[0].rotation.y = sim.spinners[i] - pieces[i].piece.speed * late
	for n in pieces:
		if not n.rods.is_empty():
			n.turn_rods(sim.belt_travel - sim.dials.belt_speed * late)
