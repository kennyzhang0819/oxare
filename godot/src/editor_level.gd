class_name EditorLevel
# What the editor does to a level's data, with nothing drawn: naming, snapping, and settling pieces onto what is under
# them. Kept apart so it can be checked headless.

const SNAPS: Array[float] = [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]
# Fields that step and round to the platform snap.
const SNAPPED := {"slab": ["y", "w", "d"], "curve": ["y", "inner", "outer"], "ramp": ["y", "w", "d", "rise"], "bridge": ["w", "d"]}
# These keep to the height step as well as platforms do.
const LAYERED := ["bridge", "plank", "seesaw", "board", "support", "gate", "tube"]

# The snap increments and the height of the ground grid, chosen in the toolbar and remembered.
static var platform_snap: float = Settings.read("editor", "platform_snap", 2.0)
static var structure_snap: float = Settings.read("editor", "structure_snap", 2.0)
static var grid_y: float = Settings.read("editor", "grid_y", 0.0)


# --- Naming ---

static func blank() -> Dictionary:
	var out := {"id": free_id("new-level"), "name": "New Level", "hidden": true, "pieces": []}
	for q: Array in [["start", 0.0], ["slab", 0.0], ["goal", -12.0], ["slab", -12.0]]:
		var p := Level.new_piece(q[0], 0, 0, q[1])
		if q[0] == "slab":
			p.d = 8.0
		out.pieces.append(p)
	return out


# The next free id after `id`: a number's next one along, else a "-copy" of it.
static func free_id(id: String) -> String:
	var taken := {}
	var highest := 0
	for l in Levels.list:
		taken[l.id] = true
		if l.id.is_valid_int():
			highest = maxi(highest, l.id.to_int())
	if not taken.has(id):
		return id
	if id.is_valid_int():
		return str(highest + 1).pad_zeros(id.length())
	var out := id + "-copy"
	var k := 2
	while taken.has(out):
		out = "%s-copy-%d" % [id, k]
		k += 1
	return out


# Sets a field, or drops it when `v` is what goes without saying, as the level files do.
static func keep(rec: Dictionary, key: String, v: Variant, unsaid: Variant) -> void:
	if v == unsaid:
		rec.erase(key)
	else:
		rec[key] = v


# --- Snapping ---

static func r3(v: float) -> float:
	return floorf(v * 1000 + 0.5) / 1000


static func to(grid: float, v: float) -> float:
	return r3(floorf(v / grid + 0.5) * grid)


static func snap(v: float) -> float:
	return to(platform_snap, v)


# Curve points snap finer than nodes, so a curve can be shaped by hand.
static func mid_snap(v: float) -> float:
	return to(minf(structure_snap, 0.5), v)


static func layer_snap(v: float) -> float:
	return to(Level.HEIGHT_STEP, v)


static func grid_of(p: Dictionary) -> float:
	return structure_snap if Level.is_structure(p) else platform_snap


# The coarser rule for a group: the structures' grid if it holds any.
static func grid_of_all(pieces: Array) -> float:
	return structure_snap if pieces.any(Level.is_structure) else platform_snap


# One arrow-key step of `n` grid lines toward `dir`: an off-grid value first lands on the next line that way, and the
# axis not being moved (dir 0) snaps to its nearest line, so a nudge always corrects onto the grid.
static func step(v: float, dir: int, grid: float, n: int) -> float:
	if dir == 0:
		return to(grid, v)
	var k := v / grid
	var first := roundf(k) + dir if absf(k - roundf(k)) < 1e-6 else ceilf(k) if dir > 0 else floorf(k)
	return to(grid, (first + dir * (n - 1)) * grid)


static func snap_heights(level: Dictionary) -> void:
	for p: Dictionary in level.pieces:
		if Level.is_platform(p) or p.type in LAYERED:
			p.y = layer_snap(p.y)


# --- Paths: a tube's, rails', a fence's or a bean's nodes in the world ---

# Each node as {at, bend, mid}, first end first; `mid` is the curve point of the segment arriving at it, if curved.
static func path_nodes(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"at": Level.origin_of(p), "bend": 0.0}]
	var place := Transform3D(Level.yaw_basis(p.rot), Level.origin_of(p))
	for n: Dictionary in p.path:
		var q := {"at": place * Vector3(n.x, n.y, n.z), "bend": n.bend}
		if n.has("mid"):
			q.mid = place * Vector3(n.mid.x, n.mid.y, n.mid.z)
		out.append(q)
	return out


# The inverse: rebuilds the piece from its nodes.
static func lay_path(p: Dictionary, nodes: Array[Dictionary]) -> void:
	var o: Vector3 = nodes[0].at
	p.x = r3(o.x)
	p.y = r3(o.y)
	p.z = r3(o.z)
	var inv := Transform3D(Level.yaw_basis(p.rot), Level.origin_of(p)).affine_inverse()
	p.path = []
	for n in nodes.slice(1):
		var q := _xyz(inv * n.at)
		q.bend = n.bend
		if n.has("mid"):
			q.mid = _xyz(inv * n.mid)
		p.path.append(q)


static func _xyz(v: Vector3) -> Dictionary:
	return {"x": r3(v.x), "y": r3(v.y), "z": r3(v.z)}


# Where the dot of the segment arriving at node k sits: its curve point, or halfway along it while straight.
static func mid_of(nodes: Array[Dictionary], k: int) -> Vector3:
	return nodes[k].get("mid", (nodes[k - 1].at + nodes[k].at) / 2)


# Pulls every curve point back inside its segment's box, after any path edit.
static func fit_mids(p: Dictionary) -> void:
	for k in p.path.size():
		var n: Dictionary = p.path[k]
		if n.has("mid"):
			n.mid = _xyz(Level.fit_mid(p, k, Vector3(n.mid.x, n.mid.y, n.mid.z)))


# How far above its nodes a path's handles sit: at the rail, the bean's centre or the tube's.
static func path_lift(p: Dictionary) -> float:
	return Level.FENCE_RAIL_Y if p.type == "fence" else p.r if p.type == "bean" else Level.TUBE_R


# --- Settling ---

# Structures snap to the placement grid and drop onto whatever platform is under them; a tube's entrance drops onto the
# platform under it, the rest of the tube staying where it is.
static func settle(level: Dictionary, p: Dictionary) -> void:
	match p.type:
		"tube", "fence", "bean":
			var y: Variant = Level.surface_at(level, p.x, p.z)
			if y != null and y != p.y:
				for n: Dictionary in p.path:
					n.y = r3(n.y - (y - p.y))
				p.y = y
			if p.type != "tube":
				for k in p.path.size():
					var w := Level.tube_node_world(p, k + 1)
					var at: Variant = Level.surface_at(level, w.x, w.z)
					if at != null:
						p.path[k].y = r3(at - p.y)
			return
		"rails":
			_attach_rails(level, p)
			return
		"plank":
			if p.get("side", false):
				attach_to_edge(level, p)
			return
	if not Level.is_structure(p):
		return
	# A side kicker snaps by its wall side, which stands against a wall on a platform's edge; a sliding one by where it
	# rests on its track, not the track's middle.
	var by := 0.0
	if p.type == "kicker" and p.has("top"):
		by = -p.w / 2 if p.get("mirror", false) else p.w / 2
	elif p.type == "kicker" and Level.is_sliding(p):
		by = Level.kicker_slide(p).at
	var o := Level.rot_xz(by, 0, p.get("rot", 0.0))
	p.x = r3(to(structure_snap, p.x + o.x) - o.x)
	p.z = r3(to(structure_snap, p.z + o.y) - o.y)
	# A column keeps the y it is given: it often stands under the platform it holds up. So does a rolled prop, or a
	# turned hole: one stood out of a wall, or cut into it, is placed by hand.
	if p.type == "column" or fmod(Level.piece_roll(p), 360) != 0 or fmod(Level.piece_tilt(p), 360) != 0 or Level.hole_turned(p):
		return
	var y: Variant = Level.surface_at(level, p.x, p.z)
	if y != null:
		p.y = y


# Hangs a side plank on the nearest open platform edge: on the edge line at the platform's top, facing in, so it falls
# out over the gap.
static func attach_to_edge(level: Dictionary, p: Dictionary) -> void:
	var e := _nearest_edge(level, Level.origin_of(p), true)
	if not e.is_empty():
		p.merge(e, true)


# Snaps each rails end onto its platform: a side end onto the nearest open edge's wall face, a top end over the
# platform beneath it, and either one's y to that platform's top. An "end" end stays put.
static func _attach_rails(level: Dictionary, p: Dictionary) -> void:
	var ns := path_nodes(p)
	for q: Array in [[p.a, ns[0]], [p.b, ns[-1]]]:
		var at: Vector3 = q[1].at
		if q[0] == "side":
			var e := _nearest_edge(level, at, false)
			if not e.is_empty():
				q[1].at = Vector3(e.x, e.y, e.z)
		elif q[0] == "top":
			var top: Variant = Level.surface_at(level, at.x, at.z)
			if top != null:
				q[1].at.y = top
	lay_path(p, ns)


# The point on an open platform edge (one with nothing level beyond it) nearest `at`, preferring edges whose top is
# near its height, as {x, y, z, rot}; empty with no edge to be had.
static func _nearest_edge(level: Dictionary, at: Vector3, on_grid: bool) -> Dictionary:
	var best := {}
	var near := INF
	for q: Dictionary in level.pieces:
		if not Level.is_platform(q):
			continue
		for poly in Level.platform_footprint(q):
			var c := Vector2.ZERO
			for v in poly:
				c += v / poly.size()
			for i in poly.size():
				var a := poly[i]
				var b := poly[(i + 1) % poly.size()]
				var length := a.distance_to(b)
				if length < 1e-6:
					continue
				var u := (b - a) / length
				var n := Vector2(-u.y, u.x)
				var m := (a + b) / 2
				if (c - m).dot(n) < 0:
					n = -n
				var top := Level.platform_height_at(q, m.x, m.y)
				var beyond: Variant = Level.surface_at(level, m.x - n.x * 0.25, m.y - n.y * 0.25)
				if beyond != null and beyond >= top - 0.01:
					continue
				var s := (Vector2(at.x, at.z) - a).dot(u)
				var v := a + u * clampf(to(structure_snap, s) if on_grid else s, 0, length)
				var d := Vector2(at.x, at.z).distance_to(v) + absf(top - at.y) * 0.5
				if d < near:
					near = d
					best = {"x": r3(v.x), "z": r3(v.y), "y": Level.platform_height_at(q, v.x, v.y), "rot": r3(rad_to_deg(atan2(n.x, n.y)))}
	return best


# Slides a new platform along +x until it is clear of every other platform.
static func place_free(level: Dictionary, p: Dictionary) -> void:
	var others := {"pieces": level.pieces + [p]}
	for tries in 400:
		if Level.platform_overlaps(others).is_empty():
			return
		p.x += 0.5


# --- Turning ---

static func _turned(v: float, by: float) -> float:
	return fposmod(v + by, 360)


# Turns pieces about the vertical. One turns about its own origin; several as one rigid group about their middle, each
# moved round it and turned the same. The middle is rounded to the coarsest grid among them, so each lands on its own.
static func turn(pieces: Array, deg: float) -> void:
	if pieces.size() > 1:
		var g := maxf(platform_snap, structure_snap if pieces.any(Level.is_structure) else 0.0)
		var box := Rect2(pieces[0].x, pieces[0].z, 0, 0)
		for p: Dictionary in pieces:
			box = box.expand(Vector2(p.x, p.z))
		var c := (box.get_center() / g + Vector2(0.5, 0.5)).floor() * g
		for p: Dictionary in pieces:
			var o := Level.rot_xz(p.x - c.x, p.z - c.y, deg)
			p.x = r3(c.x + o.x)
			p.z = r3(c.y + o.y)
	for p: Dictionary in pieces:
		if p.has("rot") or p.type in Level.ROLLED_PROPS:
			p.rot = _turned(p.get("rot", 0.0), deg)


# T: slabs and holes stand up in quarter turns, props lean by 15.
static func tilt(p: Dictionary, dir: int) -> void:
	if p.type in ["slab", "hole"]:
		p.tilt = _turned(p.get("tilt", 0.0), 90 * dir)
	elif _leans(p):
		p.tilt = _turned(p.get("tilt", 0.0), 15 * dir)


# Y: the same about the other axis; a support turns over.
static func roll(p: Dictionary, dir: int) -> void:
	if p.type == "support":
		p.roll = 0.0 if Level.support_over(p) else 180.0
	elif p.type in ["slab", "curve", "hole"]:
		p.roll = _turned(p.get("roll", 0.0), 90 * dir)
	elif _leans(p):
		p.roll = _turned(p.get("roll", 0.0), 15 * dir)


static func _leans(p: Dictionary) -> bool:
	return p.type == "kicker" and not Level.is_sliding(p) or p.type == "jump" or p.type in Level.ROLLED_PROPS


# --- The placement grid ---

# Where the line {axis = v} crosses a convex polygon, as a (low, high) span on the other axis; low >= high if nowhere.
static func _clip(q: PackedVector2Array, axis: int, v: float) -> Vector2:
	var out := Vector2(INF, -INF)
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		if (v - a[axis]) * (v - b[axis]) > 0:
			continue
		for w: float in ([a[1 - axis], b[1 - axis]] if a[axis] == b[axis] else [lerpf(a[1 - axis], b[1 - axis], (v - a[axis]) / (b[axis] - a[axis]))]):
			out = Vector2(minf(out.x, w), maxf(out.y, w))
	return out


# Lines, as pairs of points, over every platform's top at the structure snap, following a ramp's slope.
static func placement_grid(level: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	var g := structure_snap
	for p: Dictionary in level.pieces:
		if not Level.is_platform(p):
			continue
		for q in Level.platform_footprint(p):
			var box := Rect2(q[0], Vector2.ZERO)
			for v in q:
				box = box.expand(v)
			for axis in 2:
				var v := ceilf(box.position[axis] / g) * g
				while v <= box.end[axis] + 1e-6:
					var s := _clip(q, axis, v)
					if s.y - s.x > 1e-6:
						var from := Vector2(v, s.x) if axis == 0 else Vector2(s.x, v)
						var till := Vector2(v, s.y) if axis == 0 else Vector2(s.y, v)
						var n := maxi(1, ceili(s.y - s.x)) if p.type == "ramp" else 1
						for i in n:
							for t: float in [float(i) / n, float(i + 1) / n]:
								var at := from.lerp(till, t)
								out.push_back(Vector3(at.x, Level.platform_height_at(p, at.x, at.y) + 0.02, at.y))
					v += g
	return out
