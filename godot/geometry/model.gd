class_name Model
# One rigid part of a piece being put together: surfaces collected by material, so a prop of many small details is a
# single mesh with a surface to each material.

# Put under everything added next.
var frame := Transform3D.IDENTITY
var _surfs := {}

# Meshes kept by name, so pieces that look alike share theirs and draw in one go.
static var _shared := {}


func add(s: Surf, paint: Material, at := Transform3D.IDENTITY) -> void:
	if not _surfs.has(paint):
		_surfs[paint] = Surf.new()
	_surfs[paint].append(s, frame * at)


func put(s: Surf, paint: Material, at: Vector3) -> void:
	add(s, paint, Transform3D(Basis.IDENTITY, at))


func mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	for paint: Material in _surfs:
		var s: Surf = _surfs[paint]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.pos
		arrays[Mesh.ARRAY_NORMAL] = s.normal
		arrays[Mesh.ARRAY_TEX_UV] = s.uv
		arrays[Mesh.ARRAY_TEX_UV2] = s.uv2
		arrays[Mesh.ARRAY_INDEX] = s.idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, paint)
	return out


# What `draw` puts on the empty Model it is handed, as a mesh.
static func drawn(draw: Callable) -> ArrayMesh:
	var m := Model.new()
	draw.call(m)
	return m.mesh()


# The same, drawn only the first time `key` is asked for.
static func shared(key: String, draw: Callable) -> ArrayMesh:
	if not _shared.has(key):
		if _shared.size() > 500:
			_shared.clear()
		_shared[key] = drawn(draw)
	return _shared[key]
