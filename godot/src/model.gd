class_name Model
extends RefCounted
# One rigid part of a piece being put together: triangles collected by material, so a prop of many small details draws
# as a single mesh with a surface per material.

# Put under everything added next.
var frame := Transform3D.IDENTITY
var _surfs := {}


func add(s: Shapes.Surf, mat: StringName, at := Transform3D.IDENTITY) -> void:
	if not _surfs.has(mat):
		_surfs[mat] = Shapes.Surf.new()
	_surfs[mat].append(s, frame * at)


func put(s: Shapes.Surf, mat: StringName, at: Vector3) -> void:
	add(s, mat, Transform3D(Basis.IDENTITY, at))


func is_empty() -> bool:
	return _surfs.is_empty()


# The part as meshes: what throws a shadow, what does not, and what is only ever a shadow. Any may be null.
func meshes() -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = [null, null, null]
	for mat: StringName in _surfs:
		var s: Shapes.Surf = _surfs[mat]
		var k := CAST.size() - 1 if mat == &"shade" else 1 if mat in Mats.SHADOWLESS else 0
		if out[k] == null:
			out[k] = ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.pos
		arrays[Mesh.ARRAY_NORMAL] = s.normal
		arrays[Mesh.ARRAY_TEX_UV] = s.uv
		arrays[Mesh.ARRAY_INDEX] = s.idx
		out[k].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out[k].surface_set_material(out[k].get_surface_count() - 1, Mats.of(mat))
	return out


const CAST := [GeometryInstance3D.SHADOW_CASTING_SETTING_ON, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY]


# Hangs drawn meshes under `parent`, on the given drawing layers.
static func hang(parent: Node3D, made: Array[ArrayMesh], layers := 1) -> void:
	for k in made.size():
		if made[k]:
			var m := MeshInstance3D.new()
			m.mesh = made[k]
			m.cast_shadow = CAST[k]
			m.layers = layers
			parent.add_child(m)
