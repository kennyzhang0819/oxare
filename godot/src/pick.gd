class_name Pick
# What a ray hits among the drawn pieces: their own triangles, glows and guides aside.

const SEE_THROUGH: Array[StringName] = [&"aura", &"beam", &"holo", &"holo_fill", &"shade", &"start_wire", &"route", &"hole_line"]


# The nearest hit as {piece, position, normal}, or empty. `bare` leaves out what only the editor draws.
static func cast(pieces: Array[PieceNode], from: Vector3, dir: Vector3, bare := false) -> Dictionary:
	var best := {}
	var near := INF
	for n in pieces:
		if bare and n.piece.type == "hole":
			continue
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var inv := m.global_transform.affine_inverse()
			var a := inv * from
			var d := (inv.basis * dir).normalized()
			if m.mesh.get_aabb().grow(0.01).intersects_ray(a, d) == null:
				continue
			var solid := _solid(m.mesh)
			if solid == null:
				continue
			var hit := solid.intersect_ray(a, d)
			if hit.is_empty():
				continue
			var at: Vector3 = m.global_transform * hit.position
			if from.distance_to(at) < near:
				near = from.distance_to(at)
				var normal: Vector3 = (m.global_transform.basis * hit.normal).normalized()
				best = {"piece": n.index, "position": at, "normal": normal if normal.dot(dir) < 0 else -normal}
	return best


# A mesh's triangles, kept with it.
static func _solid(mesh: Mesh) -> TriangleMesh:
	if not mesh.has_meta("solid"):
		var skip := SEE_THROUGH.map(Mats.of)
		var faces := PackedVector3Array()
		for s in mesh.get_surface_count():
			if mesh is ArrayMesh and mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or mesh.surface_get_material(s) in skip:
				continue
			var arrays := mesh.surface_get_arrays(s)
			var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in arrays[Mesh.ARRAY_INDEX]:
				faces.push_back(pos[i])
		var t: TriangleMesh = null
		if not faces.is_empty():
			t = TriangleMesh.new()
			t.create_from_faces(faces)
		# A null would not be kept, and be worked out again every time.
		mesh.set_meta("solid", [t])
	return mesh.get_meta("solid")[0]
