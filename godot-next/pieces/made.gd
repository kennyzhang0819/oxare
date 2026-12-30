class_name Made
# What a piece makes for itself from its settings: nodes thrown away and made again when a setting changes, and never
# saved with its scene. A piece makes them in _build(), which it calls when it is ready and again from every setter.

const TAG := &"made"


static func again(piece: Node) -> void:
	if piece.is_node_ready():
		piece.call(&"_build")
		if piece is Node3D:
			piece.update_gizmos()


static func clear(of: Node) -> void:
	for n in of.get_children(true):
		if n.has_meta(TAG):
			n.free()


static func child(of: Node, n: Node) -> Node:
	n.set_meta(TAG, true)
	of.add_child(n, false, Node.INTERNAL_MODE_BACK)
	# With an owner, a click on it in the editor picks the piece it belongs to.
	if Engine.is_editor_hint():
		var piece := of if of.scene_file_path or not of.owner else of.owner
		if piece.is_inside_tree() and piece != piece.get_tree().edited_scene_root:
			n.owner = piece
	return n


static func mesh(of: Node3D, what: Mesh, at := Transform3D.IDENTITY, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = what
	m.transform = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	child(of, m)
	return m


static func shape(of: CollisionObject3D, what: Shape3D, at := Transform3D.IDENTITY) -> CollisionShape3D:
	var s := CollisionShape3D.new()
	s.shape = what
	s.transform = at
	# Out of sight, so the editor doesn't draw its wires over the piece; it still collides.
	s.visible = false
	child(of, s)
	return s


# --- Shapes ---

static func box(size: Vector3, r := 0.0) -> BoxShape3D:
	var s := BoxShape3D.new()
	s.size = size
	s.margin = r
	return s


static func cylinder(r: float, h: float, edge := 0.0) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	s.margin = edge
	return s


static func capsule(r: float, length: float) -> CapsuleShape3D:
	var s := CapsuleShape3D.new()
	s.radius = r
	s.height = maxf(length, 2 * r)
	return s


# Rounding is baked into the points: a margin would shrink the hull where its edges are sharp.
static func hull(points: PackedVector3Array) -> ConvexPolygonShape3D:
	var s := ConvexPolygonShape3D.new()
	s.points = points
	s.margin = 0
	return s


static func surface(t: Geo.Tris) -> ConcavePolygonShape3D:
	var s := ConcavePolygonShape3D.new()
	s.set_faces(t.soup())
	return s
