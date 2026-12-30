class_name Guide
# Lines only the editor shows: tracks, routes and the like.

const PAINT := preload("res://art/materials/guide.tres")


static func line(pts: PackedVector3Array) -> ArrayMesh:
	return _of(pts, Mesh.PRIMITIVE_LINE_STRIP)


# The twelve edges of a box about the origin.
static func box(size: Vector3) -> ArrayMesh:
	var pts := PackedVector3Array()
	for axis in 3:
		for k in 4:
			var v := -size / 2
			v[(axis + 1) % 3] *= -1 if k & 1 else 1
			v[(axis + 2) % 3] *= -1 if k & 2 else 1
			pts.push_back(v)
			v[axis] *= -1
			pts.push_back(v)
	return _of(pts, Mesh.PRIMITIVE_LINES)


static func _of(pts: PackedVector3Array, kind: Mesh.PrimitiveType) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(kind, arrays)
	out.surface_set_material(0, PAINT)
	return out
