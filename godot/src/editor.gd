class_name Editor
extends Node3D
# The level editor. Left click selects, drags and boxes; shift adds; right drag orbits and a right click deletes; the
# keys are in docs/levels.md. Every change is undoable, and nothing is kept until Save writes the level's file.

signal left
signal play(level: Dictionary, from: Dictionary)

const YELLOW := Color("ffd23f")
const CYAN := Color("2ee8ff")
const UNDO_DEPTH := 100

var level: Dictionary
# The picked node of the selected path, or the picked segment (by the node it arrives at); -1 for none.
var node := -1
var mid := -1
# Armed for "Play At": a ghost ball follows the mouse over any upward face, and a click plays from there.
var dropping := false

var _sel := {}
var _stage := Stage.new()
var _scenery := Scenery.new(Scenery.FOG_EDITOR)
var _camera: Orbit
var _overlay: Control
var _panel: EditorPanel
var _ground := MeshInstance3D.new()
# Outlines of the selection, the placement grid, the selected path's handles and the hitboxes, redrawn as they change.
var _outline := MeshInstance3D.new()
var _grid := MeshInstance3D.new()
var _handles := Node3D.new()
var _hits := Node3D.new()
var _ghost := Node3D.new()
var _marquee := Panel.new()
var _undo: Array[Dictionary] = []
# What undo took back, newest last; any new edit clears it.
var _redo: Array[Dictionary] = []
var _clipboard: Array = []
var _mouse := Vector2.ZERO
# What the left button is doing: "" nothing, "box", "pieces" or "node", from where, and the level before it.
var _doing := ""
var _from: Vector2
var _before: Dictionary
var _grab: Vector3
var _anchor := -1
var _starts := {}
var _moved := false
# The right button's press, and the piece under it.
var _right_from := Vector2.INF
var _right_on := -1
var _show_hits: bool = Settings.read("editor", "hitboxes", false)
var _hits_of := {}
var _hits_wait := 0.0
var _saving := false


func _init(on_level: Dictionary) -> void:
	level = on_level
	var s := Level.start_of(level)
	var at := Level.origin_of(s) if not s.is_empty() else Vector3.ZERO
	_camera = Orbit.new(at + Vector3(28, 36, 30), at + Vector3(10, 0, -20))
	_ground.mesh = _ground_lines()
	_ground.position.y = EditorLevel.grid_y
	Pieces._wire_ball(_ghost, Vector3(0, Level.BALL_RADIUS, 0))
	_ghost.visible = false
	for m: MeshInstance3D in [_ground, _outline, _grid]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: Node3D in [_scenery, _camera, _ground, _stage, _outline, _grid, _handles, _hits, _ghost]:
		add_child(n)
	_overlay = Ui.over(self)
	var box := Ui.box(Color(CYAN, 0.12), 0)
	box.border_color = CYAN
	box.set_border_width_all(1)
	_marquee.add_theme_stylebox_override("panel", box)
	_marquee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee.visible = false
	_overlay.add_child(_marquee)
	_panel = EditorPanel.new(self)
	_overlay.add_child(_panel)
	_panel.show_tools(false, _show_hits)


func _ready() -> void:
	_camera.make_current()
	refresh()


func _process(delta: float) -> void:
	var held := Vector2.ZERO
	if not get_viewport().gui_get_focus_owner() is LineEdit and not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_META):
		held = Vector2(Controls._axis(KEY_D, KEY_D, KEY_A, KEY_A), Controls._axis(KEY_W, KEY_W, KEY_S, KEY_S))
	if held != Vector2.ZERO:
		_camera.walk(held, delta)
	_scenery.follow(_camera.position)
	if _hits_wait > 0:
		_hits_wait -= delta
		if _hits_wait <= 0:
			_draw_hitboxes()


# --- The selection ---

func selection() -> Array:
	var out := _sel.keys()
	out.sort()
	return out


func selected() -> Array:
	return selection().map(func(i: int) -> Dictionary: return level.pieces[i])


# Selects piece `i`, or nothing with -1; `add` keeps what is selected, or lets go of one that already is.
func select(i: int, add := false) -> void:
	node = -1
	mid = -1
	if not add:
		_sel.clear()
	if i >= 0 and not (add and _sel.erase(i)):
		_sel[i] = true
	refresh()


# The one selected piece if it is a path (a tube, rails, a fence or a bean), else empty.
func path() -> Dictionary:
	var s := selected()
	return s[0] if s.size() == 1 and Level.is_path(s[0]) else {}


func pick_node(at_node: int, at_mid: int) -> void:
	node = at_node
	mid = at_mid
	refresh()


# --- Changing the level ---

# Runs `act` on the level as one step to undo. `before` is the level it started from, when that was a while ago.
func change(act: Callable, before := {}) -> void:
	if before.is_empty():
		before = level.duplicate(true)
	act.call()
	_commit(before)


func _commit(before: Dictionary) -> void:
	EditorLevel.snap_heights(level)
	if before != level:
		_undo.append(before)
		if _undo.size() > UNDO_DEPTH:
			_undo.pop_front()
		_redo.clear()
	refresh()


func undo() -> void:
	_step_back(_undo, _redo)


func redo() -> void:
	_step_back(_redo, _undo)


func _step_back(from: Array[Dictionary], to: Array[Dictionary]) -> void:
	if from.is_empty():
		return
	to.append(level)
	level = from.pop_back()
	refresh()


func add_piece(p: Dictionary) -> void:
	change(func() -> void:
		var near := selected()
		var at := Vector3(EditorLevel.snap(_camera.target.x), EditorLevel.grid_y, EditorLevel.snap(_camera.target.z))
		if near.size() == 1:
			at = Level.origin_of(near[0]) + Vector3(2, 0, 0)
		p.x = EditorLevel.r3(at.x)
		p.y = EditorLevel.r3(at.y)
		p.z = EditorLevel.r3(at.z)
		EditorLevel.place_free(level, p)
		EditorLevel.settle(level, p)
		level.pieces.append(p)
		_sel = {level.pieces.size() - 1: true})


# Adds copies of `pieces` moved by (dx, dz), and selects them.
func _insert(pieces: Array, dx: float, dz: float) -> void:
	change(func() -> void:
		_sel.clear()
		for q: Dictionary in pieces:
			var p := q.duplicate(true)
			var g := EditorLevel.grid_of(p)
			p.x = EditorLevel.to(g, p.x + dx)
			p.z = EditorLevel.to(g, p.z + dz)
			if pieces.size() == 1:
				EditorLevel.place_free(level, p)
			EditorLevel.settle(level, p)
			level.pieces.append(p)
			_sel[level.pieces.size() - 1] = true)


func duplicate_selected() -> void:
	if not _sel.is_empty():
		_insert(selected(), 2, 0)


func _copy() -> void:
	_clipboard = selected().duplicate(true)
	if not _clipboard.is_empty():
		_panel.say("Copied %d piece%s" % [_clipboard.size(), "s" if _clipboard.size() > 1 else ""])


# Lands the group's middle under the mouse, on the group's own height.
func _paste() -> void:
	if _clipboard.is_empty():
		return
	var c := Vector3.ZERO
	var low := INF
	for p: Dictionary in _clipboard:
		c += Level.origin_of(p) / _clipboard.size()
		low = minf(low, p.y)
	var at: Variant = _camera.on_level(_mouse, low)
	var g := EditorLevel.grid_of_all(_clipboard)
	if at == null:
		_insert(_clipboard, 2, 0)
	else:
		_insert(_clipboard, EditorLevel.to(g, at.x - c.x), EditorLevel.to(g, at.z - c.z))


func remove_selected() -> void:
	if _sel.is_empty():
		return
	change(func() -> void:
		var gone := selection()
		gone.reverse()
		for i: int in gone:
			level.pieces.remove_at(i)
		_sel.clear())


# --- Paths ---

# Edits the selected path's nodes, in the world, as one step.
func edit_path(act: Callable, before := {}) -> void:
	var p := path()
	if p.is_empty():
		return
	change(func() -> void:
		var ns := EditorLevel.path_nodes(p)
		act.call(ns)
		EditorLevel.lay_path(p, ns)
		# A tube's nodes stay where they are put: settling would drop its first mouth.
		if p.type != "tube":
			EditorLevel.settle(level, p)
		EditorLevel.fit_mids(p), before)


func split_node() -> void:
	var p := path()
	if p.is_empty():
		return
	var k := clampi(node, 0, p.path.size() - 1)
	edit_path(func(ns: Array[Dictionary]) -> void:
		var a: Vector3 = ns[k].at
		var b: Vector3 = ns[k + 1].at
		var m := (a + b) / 2
		# A curved segment splits at its curve point, into two straight halves.
		var at: Vector3 = ns[k + 1].get("mid", Vector3(EditorLevel.snap(m.x), EditorLevel.layer_snap(m.y), EditorLevel.snap(m.z)))
		ns[k + 1].erase("mid")
		ns.insert(k + 1, {"at": at, "bend": Level.FENCE_RAIL_CORNER if p.type == "fence" else Level.TUBE_BEND}))
	pick_node(k + 1, -1)


func remove_node() -> void:
	var p := path()
	if p.is_empty() or node < 0 or p.path.size() < 2:
		return
	var k := node
	edit_path(func(ns: Array[Dictionary]) -> void:
		ns.remove_at(k)
		if k < ns.size():
			ns[k].erase("mid")
		ns[0].erase("mid")
		ns[0].bend = 0.0)
	pick_node(-1, -1)


func extend_path() -> void:
	if path().is_empty():
		return
	edit_path(func(ns: Array[Dictionary]) -> void:
		var b: Vector3 = ns[-1].at
		var at: Vector3 = b + (b - ns[-2].at).normalized() * 4
		ns[-1].bend = Level.TUBE_BEND
		ns.append({"at": Vector3(EditorLevel.snap(at.x), EditorLevel.layer_snap(at.y), EditorLevel.snap(at.z)), "bend": 0.0}))
	pick_node(path().path.size(), -1)


func reverse_path() -> void:
	var p := path()
	edit_path(func(ns: Array[Dictionary]) -> void:
		# Each curve point belongs to the segment arriving at its node, so it moves one node along.
		var mids := ns.map(func(n: Dictionary) -> Variant: return n.get("mid"))
		ns.reverse()
		for k in ns.size():
			ns[k].erase("mid")
			if k > 0 and mids[ns.size() - k] != null:
				ns[k].mid = mids[ns.size() - k]
		ns[0].bend = 0.0
		if p.type == "rails":
			for q: Array in [["a", "b"], ["aYaw", "bYaw"]]:
				var a: Variant = p.get(q[0])
				var b: Variant = p.get(q[1])
				EditorPanel._keep(p, q[0], b, null)
				EditorPanel._keep(p, q[1], a, null))


# Moves the picked node, or the picked segment's curve point, curving it if it was straight.
func _move_node(act: Callable, before := {}) -> void:
	var k := node
	var m := mid
	edit_path(func(ns: Array[Dictionary]) -> void:
		if k >= 0:
			ns[k].at = act.call(ns[k].at)
		elif m >= 1:
			ns[m].mid = act.call(EditorLevel.mid_of(ns, m)), before)


# --- Drawing ---

# Draws the level as it now is, with everything the editor lays over it.
func refresh() -> void:
	for i: int in _sel.keys():
		if i >= level.pieces.size():
			_sel.erase(i)
	_stage.show_level(level, true)
	_mark_overlaps()
	_draw_outline()
	_grid.mesh = null
	if selected().any(Level.is_structure):
		var lines := EditorLevel.placement_grid(level)
		if not lines.is_empty():
			_grid.mesh = _lines(lines, Color(CYAN, 0.55))
	_draw_handles()
	_panel.refresh(Level.problems(level))
	if _show_hits and _hits_of != level:
		_hits_wait = 0.15


func _mark_overlaps() -> void:
	var bad := {}
	for q in Level.platform_overlaps(level):
		bad[q.x] = true
		bad[q.y] = true
	for i in _stage.pieces.size():
		var m := _stage.pieces[i].platform
		if m and m.mesh.surface_get_name(0) == str(PlatformMesh.FACE):
			m.set_surface_override_material(0, Mats.of(&"overlap") if bad.has(i) else null)


# Boxes round what is selected. A plank's is round the plank alone, turning with it.
func _draw_outline() -> void:
	var pts := PackedVector3Array()
	for i in selection():
		var n := _stage.pieces[i]
		var p: Dictionary = level.pieces[i]
		if p.type == "plank":
			pts.append_array(n.transform * n.parts[0].transform * Pieces.box_edges(Vector3(p.w, p.h, Level.PLANK_T)))
		else:
			var box := Stage.bounds(n)
			pts.append_array(Transform3D(Basis.IDENTITY, box.get_center()) * Pieces.box_edges(box.size))
	_outline.mesh = _lines(pts, YELLOW) if not pts.is_empty() else null


static func _line_mat(col: Color, over := false) -> StandardMaterial3D:
	var m := Mats._flat(col)
	if col.a < 1 or over:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = over
	m.render_priority = 10 if over else 0
	return m


static func _lines(pts: PackedVector3Array, col: Color) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	out.surface_set_material(0, _line_mat(col))
	return out


# The white ground grid, a line every 2 for 200 each way.
static func _ground_lines() -> ArrayMesh:
	var pts := PackedVector3Array()
	for k in range(-100, 101):
		for v: Array in [[Vector3(-200, 0, 2 * k), Vector3(200, 0, 2 * k)], [Vector3(2 * k, 0, -200), Vector3(2 * k, 0, 200)]]:
			pts.push_back(v[0])
			pts.push_back(v[1])
	return _lines(pts, Color("c7d6e6"))


func set_grid_y(v: float) -> void:
	EditorLevel.grid_y = EditorLevel.layer_snap(v)
	Settings.write("editor", "grid_y", EditorLevel.grid_y)
	_ground.position.y = EditorLevel.grid_y


# A ball at each node of the selected path and a smaller one half way along each segment, drawn through everything; the
# picked one is yellow. Drag a small one to bend its segment, or on a smooth path to pull a new node out of it.
func _draw_handles() -> void:
	for h in _handles.get_children():
		_handles.remove_child(h)
		h.queue_free()
	var p := path()
	if p.is_empty():
		node = -1
		mid = -1
		return
	if node > p.path.size():
		node = -1
	if mid > p.path.size():
		mid = -1
	var ns := EditorLevel.path_nodes(p)
	for k in ns.size():
		_handle(ns[k].at, 0.42 if k == node else 0.34, YELLOW if k == node else Color.WHITE, Vector2i(k, -1))
	for k in range(1, ns.size()):
		var col := Color("8fe9ff") if p.get("smooth", false) else YELLOW if k == mid else Color("5dffa8") if ns[k].has("mid") else Color("a8ffd0")
		_handle(EditorLevel.mid_of(ns, k), 0.34 if k == mid else 0.28, col, Vector2i(-1, k))


func _handle(at: Vector3, r: float, col: Color, names: Vector2i) -> void:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = 2 * r
	ball.radial_segments = 16
	ball.rings = 8
	ball.material = _line_mat(Color(col, 0.92), true)
	var m := MeshInstance3D.new()
	m.mesh = ball
	m.position = at + Vector3(0, EditorLevel.path_lift(path()), 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("names", names)
	_handles.add_child(m)


# --- Hitboxes: every collider of a fresh physics world for the level, drawn as lines ---

func toggle_hitboxes() -> void:
	_show_hits = not _show_hits
	Settings.write("editor", "hitboxes", _show_hits)
	_panel.show_tools(dropping, _show_hits)
	_hits_of = {}
	_draw_hitboxes()


func _draw_hitboxes() -> void:
	for h in _hits.get_children():
		h.queue_free()
	_hits_of = {}
	if not _show_hits or not Level.problems(level).is_empty():
		return
	_hits_of = level.duplicate(true)
	var sim := Sim.new(level)
	var mat := _line_mat(Color(Color("ff2bd6"), 0.8), true)
	for q in sim.shapes:
		var m := MeshInstance3D.new()
		m.mesh = _wire((q[0] as Shape3D).get_debug_mesh())
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.transform = PhysicsServer3D.body_get_state(q[1], PhysicsServer3D.BODY_STATE_TRANSFORM) * q[2]
		_hits.add_child(m)
	sim.free_world()


# Only the lines of a mesh that has faces as well.
static func _wire(mesh: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(s) == Mesh.PRIMITIVE_LINES:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, mesh.surface_get_arrays(s))
	return out


# --- The mouse ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		_camera.zoom(1 / event.factor)
	elif event is InputEventPanGesture:
		_camera.zoom(pow(0.95, -event.delta.y))
	elif event is InputEventMouseMotion:
		_mouse = event.position
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_camera.slide(event.relative)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_camera.turn(event.relative)
		elif dropping:
			_aim_drop()
		else:
			_drag()
	elif event is InputEventMouseButton:
		_mouse = event.position
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_camera.zoom(pow(0.95, maxf(event.factor, 0.1) if event.factor > 0 else 1.0) if event.button_index == MOUSE_BUTTON_WHEEL_UP else pow(1 / 0.95, event.factor if event.factor > 0 else 1.0))
			MOUSE_BUTTON_RIGHT:
				_right(event.pressed)
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					# A field being typed in is entered first.
					get_viewport().gui_release_focus()
					_press(event.shift_pressed)
				else:
					_release(event.shift_pressed)


func _under_mouse() -> int:
	var r := _camera.ray(_mouse)
	return Pick.cast(_stage.pieces, r[0], r[1]).get("piece", -1)


# A right click deletes what is under it; a right drag was the camera's.
func _right(down: bool) -> void:
	if down:
		_right_from = _mouse
		_right_on = _under_mouse() if not dropping else -1
	elif _mouse.distance_to(_right_from) < 4 and _right_on >= 0:
		_sel = {_right_on: true}
		remove_selected()


func _press(shift: bool) -> void:
	if dropping:
		_aim_drop()
		if _ghost.visible:
			play_level(_ghost.position)
		return
	_from = _mouse
	_before = level.duplicate(true)
	_moved = false
	if _press_handle():
		return
	var i := _under_mouse()
	if i < 0:
		_doing = "box"
		return
	if shift:
		select(i, true)
		return
	if not _sel.has(i):
		select(i)
	var at := Level.origin_of(level.pieces[i])
	var hit: Variant = _camera.on_level(_mouse, at.y)
	if hit == null:
		return
	_doing = "pieces"
	_grab = at - hit
	_anchor = i
	_starts.clear()
	for k: int in _sel:
		_starts[k] = Vector2(level.pieces[k].x, level.pieces[k].z)


func _press_handle() -> bool:
	var r := _camera.ray(_mouse)
	var names := Vector2i(-1, -1)
	var near := INF
	for h: MeshInstance3D in _handles.get_children():
		var ball: SphereMesh = h.mesh
		var hit := Geometry3D.segment_intersects_sphere(r[0], r[0] + r[1] * 1200, h.position, ball.radius)
		if not hit.is_empty() and r[0].distance_to(hit[0]) < near:
			near = r[0].distance_to(hit[0])
			names = h.get_meta("names")
	if near == INF:
		return false
	if names.y > 0 and path().get("smooth", false):
		# Pulls a new node out of the curve, dragging it from here on, all one undo.
		node = names.y - 1
		split_node()
	else:
		pick_node(names.x, names.y)
	var at := _picked_at() + Vector3(0, EditorLevel.path_lift(path()), 0)
	var on: Variant = _camera.on_level(_mouse, at.y)
	if on != null:
		_doing = "node"
		_grab = at - on
	return true


func _picked_at() -> Vector3:
	var ns := EditorLevel.path_nodes(path())
	return ns[node].at if node >= 0 else EditorLevel.mid_of(ns, mid)


func _drag() -> void:
	match _doing:
		"box":
			var box := Rect2(_from, Vector2.ZERO).expand(_mouse)
			_marquee.position = box.position
			_marquee.size = box.size
			_marquee.visible = true
		"node":
			if path().is_empty() or (node < 0 and mid < 1):
				return
			var at := _picked_at()
			var hit: Variant = _camera.on_level(_mouse, at.y + EditorLevel.path_lift(path()))
			if hit == null:
				return
			var to: Vector3 = hit + _grab
			to.x = EditorLevel.snap(to.x) if node >= 0 else EditorLevel.mid_snap(to.x)
			to.z = EditorLevel.snap(to.z) if node >= 0 else EditorLevel.mid_snap(to.z)
			if absf(to.x - at.x) < 1e-4 and absf(to.z - at.z) < 1e-4:
				return
			# Each step starts again from before the drag, so one undo takes back all of it.
			if not _undo.is_empty() and _undo[-1] == _before:
				_undo.pop_back()
			_move_node(func(v: Vector3) -> Vector3: return Vector3(to.x, v.y, to.z), _before)
		"pieces":
			_drag_pieces()


# The group moves by the snapped way of the piece held, each piece landing on its own grid.
func _drag_pieces() -> void:
	var p: Dictionary = level.pieces[_anchor]
	var hit: Variant = _camera.on_level(_mouse, Level.origin_of(_before.pieces[_anchor]).y)
	if hit == null:
		return
	var g := EditorLevel.grid_of_all(selected())
	var home: Vector2 = _starts[_anchor]
	var by := Vector2(EditorLevel.to(g, hit.x + _grab.x), EditorLevel.to(g, hit.z + _grab.z)) - home
	if not _moved and by == Vector2.ZERO or Vector2(p.x, p.z).is_equal_approx(home + by):
		return
	_moved = true
	for k: int in _starts:
		var q: Dictionary = level.pieces[k]
		q.x = EditorLevel.to(EditorLevel.grid_of(q), _starts[k].x + by.x)
		q.z = EditorLevel.to(EditorLevel.grid_of(q), _starts[k].y + by.y)
		EditorLevel.settle(level, q)
		var n := _stage.pieces[k]
		n.transform = Pieces.stand(q)
		if q.type in ["crate", "barrel", "cube"]:
			n.position.y += Level.prop_lift(q) + 0.02
	_draw_outline()
	_mark_overlaps()


func _release(shift: bool) -> void:
	var was := _doing
	_doing = ""
	_marquee.visible = false
	if was == "box":
		if not shift:
			_sel.clear()
		var box := Rect2(_from, Vector2.ZERO).expand(_mouse)
		if box.size.x > 3 or box.size.y > 3:
			for i in level.pieces.size():
				var at := Level.origin_of(level.pieces[i])
				if not _camera.is_position_behind(at) and box.has_point(_camera.unproject_position(at)):
					_sel[i] = true
		node = -1
		mid = -1
		refresh()
	elif was == "pieces" and _moved:
		_commit(_before)


# --- Playing ---

# Plays the level from its start, or from `at` facing the way the camera looks.
func play_level(at: Variant = null) -> void:
	var wrong := Level.problems(level)
	if not wrong.is_empty():
		Ui.tell(_overlay, "\n".join(wrong))
		return
	play.emit(level.duplicate(true), {} if at == null else {"at": at, "yaw": _camera.yaw})


func arm_drop(on: bool) -> void:
	dropping = on
	_ghost.visible = false
	_panel.show_tools(on, _show_hits)
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if on else Input.CURSOR_ARROW)
	if on:
		_aim_drop()


# The first upward face under the mouse; a wall or an underside in the way blocks it.
func _aim_drop() -> void:
	var r := _camera.ray(_mouse)
	var hit := Pick.cast(_stage.pieces, r[0], r[1], true)
	_ghost.visible = not hit.is_empty() and hit.normal.y >= 0.5
	if _ghost.visible:
		_ghost.position = hit.position


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# --- Saving ---

# Writes the level's file and its menu picture.
func save() -> void:
	get_viewport().gui_release_focus()
	var wrong := Level.problems(level)
	if not wrong.is_empty():
		Ui.tell(_overlay, "Fix these before saving:\n" + "\n".join(wrong))
		return
	if _saving:
		return
	var err := Levels.save(level)
	if err != "":
		_panel.say("Save failed: %s" % err, true)
		return
	_saving = true
	_panel.say("Saved %s.json" % level.id)
	# From the level as the menu will load it.
	err = await Thumbs.save(Level.validate(JSON.parse_string(Levels.text_of(level))))
	_saving = false
	if err != "":
		_panel.say("Saved %s.json, but not its thumbnail: %s" % [level.id, err], true)


# --- The keys ---

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and _key(event.physical_keycode, event.is_command_or_control_pressed(), event.shift_pressed):
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	# Save works from inside a text field too.
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_S and event.is_command_or_control_pressed():
		get_viewport().set_input_as_handled()
		save()


# Whether the key did something.
func _key(key: Key, ctrl: bool, shift: bool) -> bool:
	if ctrl:
		match key:
			KEY_Z:
				if shift:
					redo()
				else:
					undo()
			KEY_Y: redo()
			KEY_D: duplicate_selected()
			KEY_C: _copy()
			KEY_V: _paste()
			KEY_A:
				for i in level.pieces.size():
					_sel[i] = true
				refresh()
			_: return false
		return true
	match key:
		KEY_ESCAPE:
			if dropping:
				arm_drop(false)
			elif node >= 0 or mid >= 0:
				pick_node(-1, -1)
			else:
				select(-1)
			return true
		KEY_P:
			arm_drop(not dropping)
			return true
		KEY_H:
			toggle_hitboxes()
			return true
	var way: Vector2i = {KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1)}.get(key, Vector2i.ZERO)
	var up := 1 if key in [KEY_E, KEY_PAGEUP] else -1 if key in [KEY_Q, KEY_PAGEDOWN] else 0
	if (node >= 0 or mid >= 1) and not path().is_empty() and _node_key(key, way, up, shift):
		return true
	if _sel.is_empty():
		return false
	if key in [KEY_DELETE, KEY_BACKSPACE]:
		remove_selected()
	elif way != Vector2i.ZERO:
		change(func() -> void:
			for p: Dictionary in selected():
				var g := EditorLevel.grid_of(p)
				p.x = EditorLevel.step(p.x, way.x, g, 4 if shift else 1)
				p.z = EditorLevel.step(p.z, way.y, g, 4 if shift else 1)
				EditorLevel.settle(level, p))
	elif up != 0:
		change(func() -> void:
			for p: Dictionary in selected():
				p.y += up * (Level.HEIGHT_STEP if shift else Level.LAYER_H))
	elif key in [KEY_R, KEY_T, KEY_Y, KEY_M]:
		var dir := -1 if shift else 1
		change(func() -> void:
			if key == KEY_R:
				EditorLevel.turn(selected(), 90 * dir)
				return
			for p: Dictionary in selected():
				if key == KEY_T:
					EditorLevel.tilt(p, dir)
				elif key == KEY_Y:
					EditorLevel.roll(p, dir)
				elif p.type in Level.MIRRORED:
					EditorPanel._keep(p, "mirror", not p.get("mirror", false), false)
					EditorLevel.settle(level, p))
	else:
		return false
	return true


# The keys while a path's node, or a segment's curve point, is picked.
func _node_key(key: Key, way: Vector2i, up: int, shift: bool) -> bool:
	var on_node := node >= 0
	var g := (EditorLevel.platform_snap if on_node else minf(EditorLevel.structure_snap, 0.5)) * (4 if shift else 1)
	var end := "" if path().type != "rails" else "a" if node == 0 else "b" if node == path().path.size() else ""
	if way != Vector2i.ZERO:
		_move_node(func(v: Vector3) -> Vector3:
			var x := v.x + way.x * g
			var z := v.z + way.y * g
			return Vector3(EditorLevel.snap(x) if on_node else EditorLevel.mid_snap(x), v.y, EditorLevel.snap(z) if on_node else EditorLevel.mid_snap(z)))
	elif up != 0:
		var rise := 0.5 if not on_node or shift else Level.LAYER_H
		_move_node(func(v: Vector3) -> Vector3: return v + Vector3(0, up * rise, 0))
	elif key in [KEY_DELETE, KEY_BACKSPACE]:
		if on_node:
			remove_node()
		else:
			var m := mid
			edit_path(func(ns: Array[Dictionary]) -> void: ns[m].erase("mid"))
	elif key == KEY_B and on_node:
		var k := node
		edit_path(func(ns: Array[Dictionary]) -> void: ns[k].bend = 0.0 if ns[k].bend > 0 else Level.TUBE_BEND)
	elif key == KEY_R and end != "":
		change(func() -> void:
			var p := path()
			var yaw := roundf((Level.rails_end_yaw(p, end, level) + (-15 if shift else 15)) / 15) * 15
			p[end + "Yaw"] = wrapf(yaw, -180, 180))
	else:
		return false
	return true
