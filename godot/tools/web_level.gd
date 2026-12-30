class_name WebLevel
# Builds a Level out of the web version's JSON (src/levels/*.json; docs/levels.md says what its fields mean). For bringing
# a level over once, with import_web_levels.gd, and for the checks, which write their test levels this way.

# What rides a moving platform when it stands on one.
const _RIDES: Array[String] = ["fence", "block", "blockade", "pillar", "bumper", "magnet", "barrier", "crate", "barrel", "cube", "stool", "kicker", "jump", "hoop", "plank", "seesaw"]
const _SCENES := {
	"slab": "platforms/slab", "curve": "platforms/curve", "ramp": "platforms/ramp",
	"tube": "rails/tube", "rails": "rails/rails", "fence": "rails/fence", "hoop": "rails/hoop",
	"blockade": "obstacles/blockade", "barrier": "obstacles/barrier", "pillar": "obstacles/pillar", "column": "obstacles/column", "block": "obstacles/block", "support": "obstacles/support", "gate": "obstacles/gate", "bean": "obstacles/bean", "spinner": "obstacles/spinner",
	"kicker": "launchers/kicker", "jump": "launchers/jump_pad", "bumper": "launchers/bumper", "magnet": "launchers/magnet",
	"crate": "loose/crate", "barrel": "loose/barrel", "cube": "loose/cube", "plank": "loose/plank", "seesaw": "loose/seesaw", "board": "loose/board", "bridge": "loose/bridge", "stool": "loose/stool",
	"start": "marks/start", "goal": "marks/goal",
}
const _RAILS_EMBED := 0.4
const _RAILS_STUB := 0.9
const _RAILS_STUB_BEND := 1.0
const _RAILS_TOP := 0.45
const _RAILS_SINK := 0.005
const _WALL_REACH := 1.5

# How scenes are instanced so that a level saved from them keeps only what differs from each piece's own scene.
const _EDIT := PackedScene.GEN_EDIT_STATE_INSTANCE

var level := Level.new()

var _pieces: Array
# Each platform's outline in the level's x-z, for a rail to find the wall it runs into.
var _outlines: Array[PackedVector2Array] = []


static func build(data: Dictionary) -> Level:
	return WebLevel.new(data).level


func _init(data: Dictionary) -> void:
	level.name = data.get("name", "Level").to_pascal_case().validate_node_name()
	_pieces = data.pieces
	for p: Dictionary in _pieces:
		if p.type in ["slab", "curve", "ramp"] and not (p.type == "slab" and (p.get("tilt", 0.0) or p.get("roll", 0.0))):
			_outlines.append(_outline(p))
	var movers := {}
	for p: Dictionary in _pieces:
		if p.has("move"):
			movers[p] = _add(_mover(p), level)
	for p: Dictionary in _pieces:
		if p.type == "hole":
			continue
		var node := _make(p)
		var ride: Dictionary = _ride_of(p)
		if ride:
			node.transform = movers[ride].transform.affine_inverse() * node.transform
		_add(node, movers[ride] if ride else level)
		if node is Slab:
			_cut(node, p)


func _add(node: Node3D, to: Node) -> Node3D:
	to.add_child(node, true)
	node.owner = level
	return node


# --- Its picture ---

# What a level with no picture of its own framing is pictured by: its first piece of the earliest kind here.
const _FEATURED: Array[String] = ["Gate", "Tube", "Rails", "Bean", "Seesaw", "JumpPad", "Ramp", "Plank", "Bridge", "Kicker", "Spinner", "Crate", "CurvedPlatform", "Goal"]


# Adds the camera the level's picture is taken by. The level must be in the tree, for its pieces to have their shape.
func add_camera(data: Dictionary) -> void:
	var middle := Vector3.ZERO
	var r := 3.5
	var yaw := 0.0
	if data.has("thumb"):
		middle = _origin(data.thumb)
		r = data.thumb.r
		yaw = data.thumb.get("yaw", 0.0)
	else:
		for type in _FEATURED:
			var found := level.find_children("*", type, true, false)
			if not found.is_empty():
				var box := AABB()
				for m: MeshInstance3D in found[0].find_children("*", "MeshInstance3D", true, false):
					var b := m.global_transform * m.get_aabb()
					box = b if box.size == Vector3.ZERO else box.merge(b)
				# A goal's beam would otherwise set the framing.
				box.size.y = minf(box.size.y, 6)
				middle = box.get_center()
				r = maxf(3.5, box.size.length() / 2)
				break
	var camera := Camera3D.new()
	camera.name = "Picture"
	camera.fov = 40
	camera.position = middle + _yaw(yaw) * Vector3(0.55, 0.75, 1).normalized() * r * 2.1
	camera.basis = Basis.looking_at(middle - camera.position)
	level.add_child(camera)
	camera.current = false
	level.move_child(camera, 0)
	camera.owner = level


# --- Where things stand ---

static func _yaw(deg: float) -> Basis:
	return _clean(Basis(Vector3.UP, deg_to_rad(deg)))


# Quarter turns without the noise of their sines.
static func _clean(b: Basis) -> Basis:
	for k in 3:
		for i in 3:
			if absf(b[k][i] - roundf(b[k][i])) < 1e-6:
				b[k][i] = roundf(b[k][i])
	return b


static func _origin(p: Dictionary) -> Vector3:
	return Vector3(p.x, p.y, p.z)


# Rolled about z, then tilted about x, then turned about y.
static func _turn(p: Dictionary) -> Basis:
	return _clean(Basis.from_euler(Vector3(deg_to_rad(p.get("tilt", 0.0)), deg_to_rad(p.get("rot", 0.0)), deg_to_rad(p.get("roll", 0.0)))))


# How high above its y a box's or barrel's middle rests when turned, so its lowest corner is on y.
static func _rest(turn: Basis, half: Vector3, round_side := false) -> float:
	var up := Vector3(turn.x.y, turn.y.y, turn.z.y).abs()
	if round_side:
		return half.y * up.y + half.x * sqrt(maxf(0, 1 - up.y * up.y))
	return up.dot(half)


# The moving platform a piece stands on, or an empty one; a moving platform stands on its own.
func _ride_of(p: Dictionary) -> Dictionary:
	if p.has("move"):
		return p
	if p.type in _RIDES:
		for s: Dictionary in _pieces:
			if s.has("move") and not s.get("tilt", 0.0) and not s.get("roll", 0.0) and absf(p.y - s.y) < 1e-3:
				var l := _yaw(-s.rot) * (_origin(p) - _origin(s))
				if absf(l.x) <= s.w / 2.0 + 1e-3 and absf(l.z) <= s.d / 2.0 + 1e-3:
					return s
	return {}


# --- Pieces ---

func _mover(p: Dictionary) -> Mover:
	var m: Mover = load("res://pieces/platforms/mover.tscn").instantiate(_EDIT)
	m.transform = Transform3D(_yaw(p.rot), _origin(p))
	m.curve = Curve3D.new()
	m.curve.add_point(Vector3.ZERO)
	for s: Dictionary in p.move.stops:
		m.curve.add_point(Vector3(s.get("x", 0.0), s.get("y", 0.0), s.get("z", 0.0)))
	m.curve.closed = p.move.get("loop") == "loop"
	m.speed = p.move.get("speed", 3.0)
	m.wait = p.move.get("wait", 0.0)
	m.head_start = p.move.get("offset", 0.0)
	return m


func _make(p: Dictionary) -> Node3D:
	var which: String = _SCENES[p.type]
	if p.get("belt", false):
		which = "platforms/treadmill"
	elif p.type == "kicker" and p.get("track", 0.0):
		which = "loose/sliding_kicker"
	var n: Node3D = load("res://pieces/%s.tscn" % which).instantiate(_EDIT)
	n.transform = Transform3D(_turn(p) if not p.type in ["curve", "support", "plank", "seesaw", "bridge"] else _yaw(p.get("rot", 0.0)), _origin(p))
	var flat := Vector2(p.get("w", 0.0), p.get("d", 0.0))
	match p.type:
		"slab":
			n.size = flat
			if n is Slab:
				_shape_slab(n, p)
		"curve":
			n.inner = p.inner
			n.outer = p.outer
			n.sweep = int(p.get("sweep", 90))
			n.bank = p.get("roll", 0.0)
			n.bank_from_far_end = p.get("rollAt", "a") == "b"
		"ramp":
			n.size = flat
			n.rise = p.rise
		"block":
			n.size = Vector3(p.w, p.h, p.d)
		"column":
			n.height = p.get("h", 4.0)
		"support":
			n.width = p.w
			n.height = p.h
			n.reach = p.get("reach", 0.5)
			n.hanging = fposmod(p.get("roll", 0.0), 360) == 180
		"gate":
			n.size = Vector2(p.get("w", 8.0), p.get("d", 6.0))
			n.height = p.get("h", 5.0)
		"spinner":
			n.length = p.length
			n.speed = p.speed
		"kicker":
			n.size = Vector3(p.get("w", 2.5), p.get("h", 1.0), p.get("d", 3.0))
			n.deck = p.get("flat", 0.0)
			if n is SlidingKicker:
				n.track = p.track
				n.offset = p.get("offset", 0.0)
			else:
				n.top_width = p.get("top", 0.0)
				n.mirrored = p.get("mirror", false)
		"jump":
			n.size = Vector2(p.get("w", 4.0), p.get("d", 4.0))
			n.rise = p.get("rise", 6.0)
		"crate", "cube", "barrel":
			var size := Vector3(p.get("w", 2.0), p.get("h", 1.2), p.get("d", 2.0)) if p.type == "crate" else Vector3.ONE
			if p.type == "barrel":
				n.radius = p.get("r", 0.4)
				n.height = p.get("h", 1.4)
				size = Vector3(2 * n.radius, n.height, 2 * n.radius)
			elif p.type == "crate":
				n.size = size
			# Set down a hair over the surface, and by its foot rather than its middle.
			n.position += Vector3(0, _rest(n.basis, size / 2, p.type == "barrel") + 0.02, 0) - n.basis.y * size.y / 2
		"plank":
			n.size = Vector2(p.w, p.h)
			n.tilt = p.get("tilt", 0.0)
			n.on_wall = p.get("side", false)
			n.raised = p.get("base", 0.0)
			n.waits = p.get("freeze", false)
		"seesaw":
			n.size = flat
			n.height = p.get("h", 1.2)
			n.tilt = p.get("tilt", 0.0)
			n.dips = {"+z": Seesaw.Dips.NEAR_END, "-z": Seesaw.Dips.FAR_END}.get(p.get("dips", ""), Seesaw.Dips.BOTH_ENDS)
			n.waits = p.get("freeze", false)
		"board":
			n.size = Vector2(p.get("w", 4.0), p.get("d", 8.0))
			n.position.y += _rest(n.basis, Vector3(n.size.x, Plank.THICKNESS, n.size.y) / 2)
			n.waits = p.get("freeze", false)
		"bridge":
			n.size = flat
		"stool":
			n.size = Vector3(p.get("w", 2.0), p.get("h", 1.2), p.get("d", 1.0))
			n.track = p.get("track", 8.0)
			n.offset = p.get("offset", 0.0)
			if p.get("slide", "") == "z":
				n.basis = n.basis * _yaw(-90)
				n.size = Vector3(n.size.z, n.size.y, n.size.x)
		"bean":
			n.curve = _curve(_nodes(p), 0, p.get("loop") == "loop", p.get("smooth", false))
			n.length = p.get("len", 2.0)
			n.speed = p.get("speed", 6.0)
			n.wait = p.get("wait", 0.0)
			n.head_start = p.get("offset", 0.0)
			n.follows_curve = p.get("face", "") == "follow"
			n.turn = p.get("turn", 0.0)
		"tube", "fence":
			n.corner_radius = _corner(_nodes(p))
			n.curve = _curve(_nodes(p), n.corner_radius, false, p.get("smooth", false))
		"rails":
			n.rails = int(p.get("lines", 2))
			n.start = _end(p.get("a", "top"))
			n.finish = _end(p.get("b", "top"))
			n.corner_radius = 0
			n.curve = _rails_curve(p)
	return n


func _shape_slab(n: Slab, p: Dictionary) -> void:
	n.surface = Slab.Surface.GLASS if p.get("glass", false) else Slab.Surface.PLATES
	n.twist = p.get("twist", 0.0)
	n.curl = p.get("curl", 0.0)
	var by := func(side: String, key: String) -> float: return p.get("shape", {}).get(side, {}).get(key, 0.0)
	n.corner_nw = Vector2(by.call("w", "n"), by.call("n", "w"))
	n.corner_ne = Vector2(by.call("e", "n"), by.call("n", "e"))
	n.corner_se = Vector2(by.call("e", "s"), by.call("s", "e"))
	n.corner_sw = Vector2(by.call("w", "s"), by.call("s", "w"))
	n.bows = Vector4(by.call("n", "bow"), by.call("e", "bow"), by.call("s", "bow"), by.call("w", "bow"))


# Puts every hole lying flat on a slab under it.
func _cut(slab: Slab, p: Dictionary) -> void:
	if p.has("move") or slab.is_bent():
		return
	for h: Dictionary in _pieces:
		if h.type != "hole":
			continue
		var at := slab.transform.affine_inverse() * Transform3D(_turn(h), _origin(h))
		if absf(at.origin.y) > 1e-3 or absf(at.basis.y.y) < 0.9999:
			continue
		var hole: Hole = load("res://pieces/platforms/hole.tscn").instantiate(_EDIT)
		hole.transform = at
		hole.size = Vector2(h.w, h.d)
		if Geometry2D.intersect_polygons(hole.outline(), slab.outline()).is_empty():
			hole.free()
		else:
			_add(hole, slab)


# --- Paths ---

# A path's points: where, how far its corner is rounded, and a point the stretch before it curves through, if it does.
static func _nodes(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"at": Vector3.ZERO, "bend": 0.0}]
	for q: Dictionary in p.path:
		var n := {"at": Vector3(q.x, q.y, q.z), "bend": float(q.get("bend", 0.0))}
		if q.has("mid"):
			n.mid = Vector3(q.mid.x, q.mid.y, q.mid.z)
		out.append(n)
	return out


# The one radius all a path's corners are rounded to, or 0 if they differ.
static func _corner(nodes: Array[Dictionary]) -> float:
	var seen := {}
	for k in range(1, nodes.size() - 1):
		if not nodes[k].has("mid") and not nodes[k + 1].has("mid"):
			seen[nodes[k].bend] = true
	if seen.is_empty():
		return nodes[-1].bend
	return seen.keys()[0] if seen.size() == 1 else 0.0


# The path as a curve. Corners are left sharp when the piece rounds them all to `corner` itself.
static func _curve(nodes: Array[Dictionary], corner: float, closed := false, smooth := false) -> Curve3D:
	var out := Curve3D.new()
	nodes = nodes.duplicate()
	if closed and nodes[-1].at.distance_to(nodes[0].at) < 1e-6:
		var last: Dictionary = nodes.pop_back()
		nodes[0] = {"at": Vector3.ZERO, "bend": last.bend}
		if last.has("mid"):
			nodes[0].mid = last.mid
	if smooth:
		var pts := PackedVector3Array()
		for n in nodes:
			pts.push_back(n.at)
		_add_smooth(out, pts, Vector3.ZERO, Vector3.ZERO, closed)
		out.closed = closed
		return out
	var count := nodes.size()
	var reach := _reaches(nodes, closed) if corner == 0 else PackedFloat64Array()
	for k in count:
		var n := nodes[k]
		if k > 0 and n.has("mid"):
			_add_arc(out, nodes[k - 1].at, n.mid, n.at)
		elif corner == 0 and reach[k] > 1e-4:
			_add_corner(out, nodes[posmod(k - 1, count)].at, n.at, nodes[(k + 1) % count].at, reach[k])
		else:
			out.add_point(n.at)
	if closed and nodes[0].has("mid"):
		_add_arc(out, nodes[-1].at, nodes[0].mid, nodes[0].at)
		out.set_point_in(0, out.get_point_in(out.point_count - 1))
		out.remove_point(out.point_count - 1)
	out.closed = closed
	return out


# A curve through every point with no corner anywhere, leaving along `d0` and arriving along `d1` if given.
static func _add_smooth(to: Curve3D, pts: PackedVector3Array, d0: Vector3, d1: Vector3, closed := false) -> void:
	var n := pts.size()
	for i in n:
		var before := pts[posmod(i - 1, n)] if closed or i > 0 else pts[0]
		var after := pts[(i + 1) % n] if closed or i < n - 1 else pts[-1]
		var way := (after - before).normalized()
		if i == 0 and d0:
			way = d0
		elif i == n - 1 and d1:
			way = d1
		to.add_point(pts[i], -way * pts[i].distance_to(before) / 3, way * pts[i].distance_to(after) / 3)


# How far back from each corner its rounding starts, shrunk where two would overlap on one stretch.
static func _reaches(nodes: Array[Dictionary], closed: bool) -> PackedFloat64Array:
	var n := nodes.size()
	var out := PackedFloat64Array()
	for k in n:
		var next := nodes[(k + 1) % n]
		var turn := 0.0
		if (closed or (k > 0 and k < n - 1)) and not nodes[k].has("mid") and not next.has("mid"):
			turn = (nodes[k].at - nodes[k - 1].at).angle_to(next.at - nodes[k].at)
		out.push_back(nodes[k].bend * tan(turn / 2) if turn < PI - 0.02 else 0.0)
	for k in (n if closed else n - 1):
		var j := (k + 1) % n
		var share: float = nodes[k].at.distance_to(nodes[j].at) / maxf(out[k] + out[j], 1e-9)
		if share < 1:
			out[k] *= share
			out[j] *= share
	return out


# A corner at `v` rounded off from `reach` before it to `reach` after it.
static func _add_corner(to: Curve3D, a: Vector3, v: Vector3, b: Vector3, reach: float) -> void:
	var from := (v - a).normalized()
	var on := (b - v).normalized()
	var turn := from.angle_to(on)
	var handle := reach / tan(turn / 2) * 4.0 / 3 * tan(turn / 4)
	to.add_point(v - from * reach, Vector3.ZERO, from * handle)
	to.add_point(v + on * reach, -on * handle)


# From the curve's last point through `m` to `b`: round as seen from above, its height changing smoothly.
static func _add_arc(to: Curve3D, a: Vector3, m: Vector3, b: Vector3) -> void:
	var last := to.point_count - 1
	var d := 2 * (a.x * (m.z - b.z) + m.x * (b.z - a.z) + b.x * (a.z - m.z))
	var span := Vector2(b.x - a.x, b.z - a.z).length() + Vector2(m.x - a.x, m.z - a.z).length()
	if absf(d) <= 1e-3 * maxf(1, span * span):
		var q := m * 2 - (a + b) / 2
		to.set_point_out(last, (q - a) * 2 / 3)
		to.add_point(b, (q - b) * 2 / 3)
		return
	var sa := a.x * a.x + a.z * a.z
	var sm := m.x * m.x + m.z * m.z
	var sb := b.x * b.x + b.z * b.z
	var c := Vector2(sa * (m.z - b.z) + sm * (b.z - a.z) + sb * (a.z - m.z), sa * (b.x - m.x) + sm * (a.x - b.x) + sb * (m.x - a.x)) / d
	var r := Vector2(a.x, a.z).distance_to(c)
	var from := (Vector2(a.x, a.z) - c).angle()
	var through := (Vector2(m.x, m.z) - c).angle()
	var until := (Vector2(b.x, b.z) - c).angle()
	# From a to b the way round that passes through m.
	var ccw := fposmod(through - from, TAU) < fposmod(until - from, TAU)
	var total := fposmod(until - from, TAU) if ccw else -fposmod(from - until, TAU)
	var fm := (fposmod(through - from, TAU) if ccw else fposmod(from - through, TAU)) / absf(total)
	var height := func(f: float) -> float: return a.y * (f - fm) * (f - 1) / fm + m.y * f * (f - 1) / (fm * (fm - 1)) + b.y * f * (f - fm) / (1 - fm)
	var climb := func(f: float) -> float: return a.y * (2 * f - fm - 1) / fm + m.y * (2 * f - 1) / (fm * (fm - 1)) + b.y * (2 * f - fm) / (1 - fm)
	var n := maxi(1, ceili(absf(total) / (PI / 2) - 1e-3))
	var handle := r * 4.0 / 3 * tan(absf(total) / n / 4)
	for k in n + 1:
		var f := float(k) / n
		var u := Vector2.from_angle(from + total * f)
		var way := u.orthogonal() * (-1 if ccw else 1) * handle
		var out := Vector3(way.x, climb.call(f) / n / 3, way.y)
		if k == 0:
			to.set_point_out(last, out)
		else:
			to.add_point(b if k == n else Vector3(c.x + r * u.x, height.call(f), c.y + r * u.y), -out, out if k < n else Vector3.ZERO)


# --- Rails ---

static func _end(kind: String) -> Rails.End:
	return {"side": Rails.End.OPEN, "end": Rails.End.JOINED}.get(kind, Rails.End.STANDING)


# Each end leaves its platform square, through a short level stretch: out of the wall half way down it, or off a stand.
func _rails_curve(p: Dictionary) -> Curve3D:
	var nodes := _nodes(p)
	var last := nodes.size() - 1
	var lift := Rails.ride_height(int(p.get("lines", 2))) - _RAILS_SINK
	var ways: Array[Vector3] = [
		_rail_way(p, p.get("a", "top"), Vector3.ZERO, nodes[1].get("mid", nodes[1].at), p.get("aYaw")),
		_rail_way(p, p.get("b", "top"), nodes[last].at, nodes[last].get("mid", nodes[last - 1].at), p.get("bYaw")),
	]
	var tips: Array[Dictionary] = []
	for k in 2:
		var kind: String = p.get("ab"[k], "top")
		var at: Vector3 = nodes[last * k].at + Vector3(0, 0.0 if kind == "end" else (_RAILS_TOP if kind == "top" else -Platform.THICKNESS / 2) - lift, 0)
		tips.append({"at": at - ways[k] * _RAILS_EMBED if kind == "side" else at, "stub": at + ways[k] * _RAILS_STUB})
	var out := Curve3D.new()
	if p.get("smooth", false):
		var pts := PackedVector3Array([tips[0].stub])
		for k in range(1, last):
			pts.push_back(nodes[k].at)
		pts.push_back(tips[1].stub)
		_add_smooth(out, pts, ways[0], -ways[1])
		out.set_point_in(0, Vector3.ZERO)
		out.set_point_out(out.point_count - 1, Vector3.ZERO)
		out.add_point(tips[0].at, Vector3.ZERO, Vector3.ZERO, 0)
		out.add_point(tips[1].at)
	else:
		var way: Array[Dictionary] = [{"at": tips[0].at, "bend": 0.0}, {"at": tips[0].stub, "bend": _RAILS_STUB_BEND}]
		way.append_array(nodes.slice(1, last))
		var stub := {"at": tips[1].stub, "bend": _RAILS_STUB_BEND}
		if nodes[last].has("mid"):
			stub.mid = nodes[last].mid
		way.append(stub)
		way.append({"at": tips[1].at, "bend": 0.0})
		out = _curve(way, 0)
	for k in out.point_count:
		out.set_point_position(k, out.get_point_position(k) + Vector3(0, lift, 0))
	return out


# The way a rail's end heads from its platform toward the rails.
func _rail_way(p: Dictionary, kind: String, node: Vector3, toward: Vector3, yaw: Variant) -> Vector3:
	if yaw != null:
		return _yaw(yaw) * Vector3.FORWARD
	if kind == "side":
		var at := _origin(p) + _yaw(p.rot) * node
		var out := _wall_way(Vector2(at.x, at.z))
		if out:
			return _yaw(-p.rot) * Vector3(out.x, 0, out.y)
	var v := toward - node
	v.y = 0
	return v.normalized() if v.length() > 1e-6 else Vector3.FORWARD


# The way out of the nearest platform wall, or zero if none is near.
func _wall_way(at: Vector2) -> Vector2:
	var best := _WALL_REACH
	var out := Vector2.ZERO
	for q in _outlines:
		for i in q.size():
			var a := q[i]
			var b := q[(i + 1) % q.size()]
			var off := at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))
			if a.distance_to(b) > 1e-6 and off < best:
				best = off
				var e := (b - a).normalized()
				out = Vector2(e.y, -e.x)
				if Geometry2D.is_point_in_polygon((a + b) / 2 + out * 0.01, q):
					out = -out
	return out


static func _outline(p: Dictionary) -> PackedVector2Array:
	var flat := Poly.rect(p.get("w", 0.0), p.get("d", 0.0))
	if p.type == "curve":
		var s := CurveStrip.new(p.inner, p.outer, p.get("sweep", 90.0))
		flat.clear()
		var us := s.stations()
		for u in us:
			flat.push_back(s.at(u, s.outer))
		us.reverse()
		for u in us:
			flat.push_back(s.at(u, s.inner))
	var out := PackedVector2Array()
	for v in flat:
		var q := _origin(p) + _yaw(p.get("rot", 0.0)) * Vector3(v.x, 0, v.y)
		out.push_back(Vector2(q.x, q.z))
	return out
