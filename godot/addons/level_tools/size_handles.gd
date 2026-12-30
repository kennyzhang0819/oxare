@tool
extends EditorNode3DGizmoPlugin
# Handles on every piece that has a size. Pulling a side moves that side alone, half a unit at a time, so platforms stay on
# the grid their floors are welded on; with Alt held the far side moves too.

const _STEP := 0.5

var undo: EditorUndoRedoManager


func _init() -> void:
	create_handle_material("sides")


func _get_gizmo_name() -> String:
	return "Piece sizes"


func _has_gizmo(node: Node3D) -> bool:
	var script: Script = node.get_script()
	return script != null and script.resource_path.begins_with("res://pieces/") and not _sides(node).is_empty()


# Every side of `node` that can be pulled: the property it sets, which part of it (or -1 for all of it), the way it is
# pulled, and where it is.
static func _sides(node: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var top := 0.0
	if "size" in node:
		var flat: bool = node.size is Vector2
		var half := Vector3(node.size.x, 0, node.size.y if flat else node.size.z) / 2
		top = 0.0 if flat else node.size.y / 2
		for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			out.append({"of": &"size", "part": 0 if way.x else 1 if flat else 2, "way": way, "at": way * half + Vector3(0, top, 0), "paired": true})
		if not flat:
			out.append({"of": &"size", "part": 1, "way": Vector3.UP, "at": Vector3(0, node.size.y, 0), "paired": false})
	for key: StringName in [&"height", &"rise"]:
		# A jump pad's rise is how far it throws, not a side of it.
		if key in node and not node is JumpPad:
			out.append({"of": key, "part": -1, "way": Vector3.UP, "at": Vector3(0, node.get(key), -node.size.y / 2 if node is Ramp else 0.0), "paired": false})
	for key: StringName in [&"radius", &"reach", &"outer"]:
		if key in node and node.get(key) is float and not node is Support:
			out.append({"of": key, "part": -1, "way": Vector3.RIGHT, "at": Vector3(node.get(key), 0, 0), "paired": false})
	if "length" in node:
		var way := Vector3.BACK if node is Roller else Vector3.RIGHT
		if node is Roller or node is Spinner:
			out.append({"of": &"length", "part": -1, "way": way, "at": way * node.length / 2, "paired": false, "half": true})
	if node is Pendulum or node is Booster:
		out.append({"of": &"width", "part": -1, "way": Vector3.RIGHT, "at": Vector3(node.width / 2, 0, 0), "paired": false, "half": true})
	return out


func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	var at := PackedVector3Array()
	for side in _sides(gizmo.get_node_3d()):
		at.push_back(side.at)
	if not at.is_empty():
		gizmo.add_handles(at, get_material("sides", gizmo), PackedInt32Array())


func _get_handle_name(gizmo: EditorNode3DGizmo, id: int, _secondary: bool) -> String:
	return str(_sides(gizmo.get_node_3d())[id].of).capitalize()


# What to go back to: the property as it is and where the piece stands.
func _get_handle_value(gizmo: EditorNode3DGizmo, id: int, _secondary: bool) -> Variant:
	var node := gizmo.get_node_3d()
	return [node.get(_sides(node)[id].of), node.position]


func _begin_handle_action(gizmo: EditorNode3DGizmo, id: int, secondary: bool) -> void:
	_from = _get_handle_value(gizmo, id, secondary)
	_side = _sides(gizmo.get_node_3d())[id]
	_frame = gizmo.get_node_3d().global_transform


var _from: Array
var _side: Dictionary
var _frame: Transform3D


func _set_handle(gizmo: EditorNode3DGizmo, _id: int, _secondary: bool, camera: Camera3D, point: Vector2) -> void:
	var node := gizmo.get_node_3d()
	var start: Vector3 = _frame * _side.at
	var way: Vector3 = (_frame.basis * _side.way).normalized()
	var eye := camera.project_ray_origin(point)
	var nearest := Geometry3D.get_closest_points_between_segments(start - way * 1000, start + way * 1000, eye, eye + camera.project_ray_normal(point) * 4000)
	var pulled := (nearest[0] - start).dot(way)
	var both: bool = _side.paired and Input.is_key_pressed(KEY_ALT)
	var was: Variant = _from[0]
	var old: float = was if _side.part < 0 else was[_side.part]
	var now := snappedf(old + pulled * (2 if both or _side.get("half", false) else 1), _STEP)
	if _side.of != &"rise":
		now = maxf(now, _STEP)
	if _side.part < 0:
		node.set(_side.of, now)
	else:
		was[_side.part] = now
		node.set(_side.of, was)
	if _side.paired:
		# As the piece took it, which may be less than was asked.
		var grown: float = node.get(_side.of)[_side.part] - old
		node.position = _from[1] if both else _from[1] + node.basis * _side.way * grown / 2


func _commit_handle(gizmo: EditorNode3DGizmo, _id: int, _secondary: bool, restore: Variant, cancel: bool) -> void:
	var node := gizmo.get_node_3d()
	if cancel:
		node.set(_side.of, restore[0])
		node.position = restore[1]
		return
	undo.create_action("Size %s" % node.name)
	undo.add_do_property(node, _side.of, node.get(_side.of))
	undo.add_do_property(node, &"position", node.position)
	undo.add_undo_property(node, _side.of, restore[0])
	undo.add_undo_property(node, &"position", restore[1])
	undo.commit_action()
