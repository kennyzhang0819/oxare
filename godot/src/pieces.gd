class_name Pieces
# How each kind of piece is drawn. A piece is a node holding its fixed part, and a node for each part the physics
# poses; every model is kept and shared by the pieces that look alike. Platforms are drawn by platform.gd.

# Paint stands off a face in layers, three of them fitting in Level.PAINT, so nothing drawn on a prop reads as a ledge
# the ball would not feel.
const PAINT := Level.PAINT
const LAYER := Level.PAINT / 3.5
const FLAT_UP := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)

static var _models := {}


# The meshes called `key`, made by `draw` (which is handed an empty Model) the first time.
static func _model(key: String, draw: Callable) -> Array[ArrayMesh]:
	if not _models.has(key):
		if _models.size() > 600:
			_models.clear()
		var m := Model.new()
		draw.call(m)
		_models[key] = m.meshes()
	return _models[key]


static func _at(v: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b, v)


# Turned by `x`, then by `y`, in radians.
static func _turn(y: float, x := 0.0) -> Basis:
	return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, x)


# What a piece is made of besides where it stands, so two that look alike share their models.
static func _look(p: Dictionary, keys: Array) -> String:
	var out: String = p.type
	for k: String in keys:
		out += " %s" % p.get(k, 0)
	return out


# --- Building a piece ---

# Where a piece's node stands. Only these lean as a whole; the tilt or roll of the rest is drawn into the piece itself.
static func stand(p: Dictionary) -> Transform3D:
	if p.type in ["slab", "kicker", "jump", "hole"] or p.type in Level.ROLLED_PROPS:
		return Level.frame_of(p)
	return Transform3D(Level.yaw_basis(p.get("rot", 0.0)), Level.origin_of(p))


# Draws `p` under `node`, standing where it stands before anything moves it. `level` is what it reads its holes and
# the platforms round it from. With `editor` it also shows what play leaves out: holes, tracks and routes.
static func draw(node: PieceNode, p: Dictionary, level: Dictionary, editor: bool) -> void:
	node.transform = stand(p)
	match p.type:
		"slab", "curve", "ramp":
			_platform(node, p, level, editor)
		"rails":
			Model.hang(node, _meshes(_rails.bind(p, level)))
		"fence":
			Model.hang(node, _meshes(_fence.bind(p)))
		"tube":
			Model.hang(node, _meshes(_tube.bind(p)))
		"hoop":
			Model.hang(node, _model("hoop", func(m: Model) -> void: _rail_ring(m, Geo.Ring.new(Vector3(0, Level.TUBE_R, 0), Vector3(0, 0, 1), Vector3(0, 0, 1)))))
		"block":
			Model.hang(node, _model(_look(p, ["w", "h", "d"]), func(m: Model) -> void:
				for b in Level.piece_boxes(p):
					m.put(Shapes.rounded_box(b.size, Level.BLOCK_R, 4, PlatformMesh.TILE), &"block", b.at)))
		"blockade": Model.hang(node, _model("blockade", _blockade))
		"barrier": Model.hang(node, _model("barrier", _barrier))
		"pillar": Model.hang(node, _model("pillar", _pillar))
		"bumper": Model.hang(node, _model("bumper", _bumper))
		"magnet": Model.hang(node, _model("magnet", _magnet))
		"start":
			Model.hang(node, _model("start", _start_pad))
			if editor:
				_wire_ball(node, Vector3(0, Level.START_PAD_REST, 0))
		"goal": Model.hang(node, _model(_look(p, ["r"]), _goal.bind(p.r)))
		"column": Model.hang(node, _model(_look(p, ["h"]), _column.bind(p.h)))
		"support": Model.hang(node, _model(_look(p, ["w", "h", "reach", "roll"]), _support.bind(p)))
		"jump": Model.hang(node, _model(_look(p, ["w", "d"]), _jump.bind(p)))
		"crate", "barrel", "cube":
			node.transform.origin.y += Level.prop_lift(p) + 0.02
			match p.type:
				"crate": Model.hang(node, _model(_look(p, ["w", "h", "d"]), func(m: Model) -> void: m.add(Shapes.rounded_box(Vector3(p.w, p.h, p.d), Level.crate_round(p.w, p.h, p.d), 6), &"crate")))
				"barrel": Model.hang(node, _model(_look(p, ["r", "h"]), _barrel.bind(p.r, p.h)))
				"cube": Model.hang(node, _model("cube", _cube.bind(Level.CUBE_S)))
		"bridge": _bridge(node, p)
		"gate": _gate(node, p)
		"plank": _plank(node, p)
		"seesaw": _seesaw(node, p, editor)
		"board":
			var turn := Basis(Vector3.RIGHT, deg_to_rad(p.tilt)) * Basis(Vector3(0, 0, 1), deg_to_rad(p.get("roll", 0.0)))
			node.part(_at(Vector3(0, Level.board_lift(p), 0), turn), _model(_look(p, ["w", "d"]), _tilting_board.bind(p.w, Level.PLANK_T, p.d)))
		"stool": _stool(node, p, editor)
		"bean": _bean(node, p, editor)
		"kicker": _kicker(node, p, editor)
		"spinner":
			Model.hang(node, _model("spinner hub", func(m: Model) -> void:
				var h := Level.SPINNER_HEIGHT + 0.05
				m.put(Shapes.cylinder(Level.SPINNER_HUB_R, h, 48), &"block", Vector3(0, h / 2, 0))))
			node.part(_at(Vector3(0, Level.SPINNER_HEIGHT / 2, 0)), _model(_look(p, ["length"]), func(m: Model) -> void: m.add(Shapes.box(Vector3(p.length, Level.SPINNER_HEIGHT, Level.SPINNER_WIDTH)), &"spinner")))
		"hole":
			if editor:
				_hole(node, p)


# Meshes for a piece too much its own shape to share.
static func _meshes(draw_it: Callable) -> Array[ArrayMesh]:
	var m := Model.new()
	draw_it.call(m)
	return m.meshes()


# --- Platforms ---

static func _platform(node: PieceNode, p: Dictionary, level: Dictionary, editor: bool) -> void:
	var cuts: Array[PackedVector2Array] = []
	if p.type == "slab":
		if Level.is_tilted(p):
			cuts = Level.hole_cuts(level, p)
		else:
			for h in Level.holes_on(level, p):
				var local := PackedVector2Array()
				for v in h:
					local.push_back(Level.rot_xz(v.x - p.x, v.y - p.z, -p.rot))
				cuts.append(local)
	var made := PlatformMesh.of_piece(p, cuts)
	var glass := Level.is_glass(p) and not Level.is_belt(p)
	var kinds: Array[int] = [PlatformMesh.WALL, PlatformMesh.LIP, PlatformMesh.BORDER]
	if not glass:
		kinds.push_front(PlatformMesh.FACE)
	_platform_part(node, made.to_mesh(kinds), true)
	if glass:
		_platform_part(node, made.to_mesh([PlatformMesh.FACE]), false)
	if Level.is_belt(p):
		_belt(node, p)
	if editor and Level.is_moving(p):
		_route(node, p)


const PLATFORM_MATS := {PlatformMesh.FACE: &"platform", PlatformMesh.WALL: &"edge", PlatformMesh.LIP: &"rim", PlatformMesh.BORDER: &"border"}


static func _platform_part(node: PieceNode, mesh: ArrayMesh, solid: bool) -> void:
	for k in mesh.get_surface_count():
		mesh.surface_set_material(k, Mats.of(PLATFORM_MATS[int(mesh.surface_get_name(k))] if solid else &"glass"))
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if solid else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(m)
	if solid:
		node.platform = m


# Treadmill: the opening's walls (a dark box seen from inside, so it looks the same from below) and its rods, all of it
# in the opening's own shade. Each rod starts turned back by its own z over its radius, so the chevrons on the rods' tops line up into one pattern.
static func _belt(node: PieceNode, p: Dictionary) -> void:
	var b := Level.belt_rods(p)
	var mid := Vector3(0, -Level.PLATFORM_THICKNESS / 2, 0)
	Model.hang(node, _model("bed %s %s" % [b.ox, b.oz], func(m: Model) -> void: m.put(Shapes.box(Vector3(2 * b.ox, Level.PLATFORM_THICKNESS, 2 * b.oz)), &"bed", mid)), Scenery.SHADED)
	var rod := _model("rod %s %s" % [b.r, b.half], func(m: Model) -> void:
		var s := Shapes.tube_side(b.r, 2 * b.half, 48)
		for i in s.uv.size():
			s.uv[i].y = 1 - (1 - s.uv[i].y) * 2 * b.half / Textures.BELT_TILE
		# Laid along x, its picture going round the way the rod turns.
		m.add(s, &"rod", _at(Vector3.ZERO, Basis(Vector3(0, 0, 1), -PI / 2))))
	for z: float in b.z:
		var r := Node3D.new()
		r.position = mid + Vector3(0, 0, z)
		Model.hang(r, rod, Scenery.SHADED)
		node.add_child(r)
		node.rods.append(r)
	node.rod_r = b.r
	node.turn_rods(0)


# --- Props that stay put ---

static func _blockade(m: Model) -> void:
	var w := Level.BLOCKADE_W
	var h := Level.BLOCKADE_H
	var d := Level.BLOCKADE_D
	m.put(Shapes.rounded_box(Vector3(w, h, d), Level.BLOCKADE_R), &"body", Vector3(0, h / 2, 0))
	m.add(Shapes.rect(w - 0.7, d - 0.7), &"top", _at(Vector3(0, h + PAINT, 0), FLAT_UP))
	for q: Array in [[0.0, d / 2, w], [PI, d / 2, w], [PI / 2, w / 2, d], [-PI / 2, w / 2, d]]:
		var b := _turn(q[0])
		m.add(Shapes.rect(q[2] - 0.4, h - 0.4), &"panel", _at(b * Vector3(0, h / 2, q[1] + PAINT * 0.8), b))


# A rounded white pod on two legs with a cyan band along its bottom, a circuit panel on each long face and a louvred
# grille on each end. The pod fills its collider exactly.
static func _barrier(m: Model) -> void:
	var r := Level.BARRIER_R
	var w := Level.BARRIER_W
	var d := Level.BARRIER_D
	var y0 := Level.BARRIER_LEG
	var h := Level.BARRIER_H - y0
	m.put(Shapes.rounded_box(Vector3(w, h, d), r), &"body", Vector3(0, y0 + h / 2, 0))
	for yaw: float in [0.0, PI]:
		var b := _turn(yaw)
		m.add(Shapes.rect(w - 2 * r, 0.1), &"glow", _at(b * Vector3(0, y0 + r + 0.06, d / 2 + PAINT), b))
		m.add(Shapes.rect(w * 0.6, h * 0.4), &"barrier_panel", _at(b * Vector3(0, y0 + h * 0.62, d / 2 + PAINT), b))
		b = _turn(yaw + PI / 2)
		m.add(Shapes.rect(d - 2 * r, h * 0.4), &"grille", _at(b * Vector3(0, y0 + h * 0.62, w / 2 + PAINT), b))
	for x: float in [Level.BARRIER_LEG_X, -Level.BARRIER_LEG_X]:
		m.put(Shapes.cylinder(Level.BARRIER_LEG_R, y0 + 0.1, 24), &"body", Vector3(x, (y0 + 0.1) / 2, 0))


# A slatted column with a domed cap and a glowing base ring.
static func _pillar(m: Model) -> void:
	var r := Level.PILLAR_R
	var top := Level.PILLAR_H - Level.PILLAR_CAP
	var c: Dictionary = Level.PILLAR_COLLAR
	var g: Dictionary = Level.PILLAR_RING
	m.put(Shapes.tube_side(r, top, 64), &"pillar", Vector3(0, top / 2, 0))
	m.put(Shapes.cylinder(r + c.r, c.h, 64), &"body", Vector3(0, top + c.h / 2, 0))
	m.put(Shapes.ball(r + c.r, 32, 12, true, (Level.PILLAR_CAP - c.h) / (r + c.r)), &"body", Vector3(0, top + c.h, 0))
	m.put(Shapes.cylinder(r + g.r, g.h, 64), &"glow", Vector3(0, g.h / 2, 0))


# A nest: a plain white side rounding onto a flat rim with the lit ring, and the centre carved into a bowl of rings.
static func _start_pad(m: Model) -> void:
	var prof := Level.start_pad_profile()
	var e := Level.START_PAD_EDGE_N
	m.add(Shapes.revolve(prof.slice(0, e + 2), 48), &"pad_side")
	m.add(Shapes.revolve(prof.slice(e + 1, e + 3), 48, Level.START_PAD_R), &"pad_top")
	m.add(Shapes.revolve(prof.slice(e + 2), 48, Level.START_PAD_BOWL), &"pad_centre")


# The bumper's and the magnet's profiles, a material to each band, the last of them the round circuit board.
static func _bands(m: Model, bands: Array[PackedVector2Array], mats: Array[StringName]) -> void:
	for i in bands.size():
		m.add(Shapes.revolve(bands[i], 48, bands[-1][0].x), mats[i])


static func _bumper(m: Model) -> void:
	_bands(m, Level.bumper_profile(), [&"body", &"rubber", &"body", &"bumper_top"])


# With the red aura lying on the surface out to its reach.
static func _magnet(m: Model) -> void:
	_bands(m, Level.magnet_profile(), [&"magnet_glow", &"magnet_lower", &"magnet_groove", &"magnet_upper", &"magnet_glow", &"body", &"bumper_top"])
	m.add(Shapes.rect(2 * Level.MAGNET_REACH, 2 * Level.MAGNET_REACH), &"aura", _at(Vector3(0, PAINT, 0), FLAT_UP))


# A spoked disc with a cyan ring and a tall beam of light fading upward.
static func _goal(m: Model, r: float) -> void:
	var h := Level.GOAL_DISC_H
	var ring: Dictionary = Level.GOAL_RING
	m.put(Shapes.tube_side(r, h, 64), &"top", Vector3(0, h / 2, 0))
	m.put(Shapes.disc(r, 64), &"disc", Vector3(0, h, 0))
	m.put(Shapes.smooth(Geo.torus(r + ring.gap, ring.tube)), &"glow", Vector3(0, ring.y, 0))
	for k: float in [0.7, 0.3]:
		m.put(Shapes.tube_side(r * k, Level.GOAL_BEAM_H, 32), &"beam", Vector3(0, Level.GOAL_BEAM_H / 2, 0))


# A white drum with eight slate strips down it, a pale foot and head with a cyan band just inside each, and every four
# layers up a pale band between two cyan lines.
static func _column(m: Model, h: float) -> void:
	var r := Level.COLUMN_R
	m.put(Shapes.tube_side(r, h, 48), &"body", Vector3(0, h / 2, 0))
	m.put(Shapes.disc(r, 48), &"slate", Vector3(0, h, 0))
	m.add(Shapes.disc(r, 48, false), &"slate")
	for k in 8:
		m.put(Shapes.tube_side(r + PAINT / 2, h, 2, k * PI / 4, 0.08), &"slate", Vector3(0, h / 2, 0))
	var band := func(y0: float, y1: float, mat: StringName) -> void:
		if y0 >= 0 and y1 <= h and y1 > y0:
			m.put(Shapes.tube_side(r + PAINT, y1 - y0, 48), mat, Vector3(0, (y0 + y1) / 2, 0))
	band.call(0.0, 0.18, &"pale")
	band.call(0.26, 0.36, &"glow")
	band.call(h - 0.18, h, &"pale")
	band.call(h - 0.36, h - 0.26, &"glow")
	var y := 4.0
	while y <= h - 0.6:
		band.call(y - 0.24, y - 0.16, &"glow")
		band.call(y - 0.12, y + 0.12, &"pale")
		band.call(y + 0.16, y + 0.24, &"glow")
		y += 4


# Support pillars: a white column per pillar, its foot curving straight into the lower platform's wall.
static func _support(m: Model, p: Dictionary) -> void:
	# One hanging from above is turned over about its platform's middle.
	var home := _at(Vector3(0, -Level.PLATFORM_THICKNESS, 0), Basis(Vector3(0, 0, 1), PI)) if Level.support_over(p) else Transform3D.IDENTITY
	for c in Level.support_pillars(p):
		m.frame = home * _at(Vector3(c.x, 0, c.z))
		m.add(_support_body(c.y1, Level.support_reach(p), Level.support_bend(p)), &"body")
		_support_trim(m, c.y1, Level.support_bend(p))


# One pillar in its own frame (centred on the stem, x across it): the stem from the upper platform's underside `top`
# straight down, a quarter bend toward local -z, and a short foot running into the lower platform's side wall.
static func _support_body(top: float, reach: float, ri: float) -> Shapes.Surf:
	var d := Level.SUPPORT_D
	var b := 0.07
	var t := Level.PLATFORM_THICKNESS
	var yl1 := -t / 2 + d / 2
	var yl0 := -t / 2 - d / 2
	var c := Vector2(-d / 2 - ri, yl1 + ri)
	var ro := ri + d
	# A hair inside the wall, so no seam shows.
	var wall := -reach - 0.05
	# The outline is x = local z, y = y, inset by the bevel so the finished pillar is SUPPORT_W x SUPPORT_D.
	var s := PackedVector2Array([Vector2(d / 2 - b, top - b), Vector2(-d / 2 + b, top - b)])
	for k in 17:
		s.push_back(c + Vector2.from_angle(-PI / 2 * k / 16) * (ri + b))
	s.push_back(Vector2(wall, yl1 - b))
	s.push_back(Vector2(wall, yl0 + b))
	for k in 17:
		s.push_back(c + Vector2.from_angle(-PI / 2 + PI / 2 * k / 16) * (ro - b))
	var bar := Shapes.bar(s, Level.SUPPORT_W - 2 * b, b)
	var out := Shapes.Surf.new()
	out.append(bar, _at(Vector3.ZERO, Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0))))
	return out


# A pillar's trim up to `top`, in its own frame. Near each end of the straight stem a slate collar runs round it,
# dipping on the front and back faces. Each stretch of stem between them carries, front and back, a slate panel ribbed
# in pale grey inside a pale border between two cyan lines, and an ear out each side with a slate pad on its faces.
static func _support_trim(m: Model, top: float, bend: float) -> void:
	var w := Level.SUPPORT_W
	var d := Level.SUPPORT_D
	var b := 0.07
	var yb := -Level.PLATFORM_THICKNESS / 2 + d / 2 + bend
	# Paint on the faces at +-z.
	var faces := func(z: float, s: Shapes.Surf, mat: StringName, layer: int) -> void:
		for yaw: float in [0.0, PI]:
			m.add(s, mat, _at(_turn(yaw) * Vector3(0, 0, z + PAINT / 2 + layer * LAYER), _turn(yaw)))
	var t := 0.07
	var c := 0.1
	var hw := w / 2 - b
	for q: Vector2 in [Vector2(top - 0.45, 1), Vector2(yb + 0.25, -1)]:
		var ye := q.x + q.y * c
		var line := PackedVector2Array([Vector2(-hw, ye), Vector2(-hw + c, q.x), Vector2(hw - c, q.x), Vector2(hw, ye)])
		for i in range(3, -1, -1):
			line.push_back(line[i] - Vector2(0, q.y * t))
		faces.call(d / 2, Shapes.patch(line), &"slate", 0)
		for yaw: float in [PI / 2, -PI / 2]:
			m.add(Shapes.rect(d - 2 * b, t), &"slate", _at(_turn(yaw) * Vector3(0, ye - q.y * t / 2, w / 2 + PAINT / 2), _turn(yaw)))
	var pw := w * 0.42
	for st in Level.pillar_stretches(yb, top):
		var y := Vector2(0, st.ym)
		var ph: float = st.ph
		var nr := maxi(3, roundi((ph - 0.16) / 0.11))
		var pitch := (ph - 0.16) / nr
		faces.call(d / 2, Shapes.patch(Shapes.round_rect(pw + 0.08, ph + 0.08, 0.12, y)), &"pale", 0)
		faces.call(d / 2, Shapes.patch(Shapes.round_rect(pw, ph, 0.09, y)), &"slate", 1)
		for i in nr:
			faces.call(d / 2, Shapes.patch(Shapes.round_rect(pw - 0.12, pitch * 0.45, 0.015, y + Vector2(0, (i + 0.5) * pitch - (ph - 0.16) / 2), 2)), &"pale", 2)
		for x: float in [-1.0, 1.0]:
			faces.call(d / 2, Shapes.patch(Shapes.round_rect(0.035, ph * 0.9, 0.0175, y + Vector2(x * (pw / 2 + 0.1), 0), 3)), &"glow", 0)
			m.add(_rounded_pairs(Level.pillar_ear(st, x), Level.PILLAR_EAR.r), &"body")
			faces.call(Level.PILLAR_EAR.d / 2, Shapes.patch(Shapes.round_rect(0.11, ph * 0.37, 0.05, y + Vector2(x * (w / 2 + 0.08), 0))), &"slate", 0)


# A rounded solid from corners listed in pairs, one from each of its two matching ends.
static func _rounded_pairs(corners: PackedVector3Array, r: float) -> Shapes.Surf:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in range(0, corners.size(), 2):
		a.push_back(corners[i])
		b.push_back(corners[i + 1])
	return Shapes.rounded_solid(a, b, r)


# --- Kickers and jump pads ---

# A dark plate w x d with well rounded corners, striped across in thick light and dark bands kept inside its corners,
# lying level.
static func _vent(m: Model, w: float, d: float) -> void:
	var r := _vent_round(w, d)
	m.add(Shapes.patch(Shapes.round_rect(w, d, r)), &"tread", _at(Vector3(0, LAYER, 0), FLAT_UP))
	var sl := d - 0.1
	var n := maxi(3, roundi(sl / 0.22))
	var pitch := sl / n
	for k in n:
		var z := -sl / 2 + (k + 0.5) * pitch
		var length := w - 0.1 - 2 * _corner_at(d / 2 - absf(z) - pitch / 4, r)
		if length >= 0.05:
			m.add(Shapes.rect(length, pitch / 2), &"pale", _at(Vector3(0, 2 * LAYER, z), FLAT_UP))


static func _vent_round(w: float, d: float) -> float:
	return minf(0.35, 0.3 * minf(w, d))


# How far a corner of radius `r` eats into a stripe `end` short of the plate's edge.
static func _corner_at(end: float, r: float) -> float:
	return r - sqrt(maxf(0, r * r - (r - end) * (r - end))) if end < r else 0.0


# A white wedge with a dark tread inset on its slope, pale slats across the tread and an orange light strip along each
# side of it; a deck past the high edge carries the same tread, flat. A sliding kicker's strips are green, with < >
# chevrons at the foot of its slope; its track shows only in the editor.
static func _kicker(node: PieceNode, p: Dictionary, editor: bool) -> void:
	var made := _model(_look(p, ["w", "d", "h", "flat", "top", "mirror", "track"]), _kicker_body.bind(p))
	if not Level.is_sliding(p):
		Model.hang(node, made)
		return
	var slide := Level.kicker_slide(p)
	if editor:
		_track(node, Vector3(p.w, p.h, p.d + p.get("flat", 0.0)), Vector3(slide.lo, 0, 0), Vector3(slide.hi, 0, 0))
	node.part(_at(Vector3(slide.at, 0, 0)), made)


static func _kicker_body(m: Model, p: Dictionary) -> void:
	var f: float = p.get("flat", 0.0)
	var h: float = p.h
	var sliding := Level.is_sliding(p)
	var hull := Level.kicker_hull(p)
	m.add(_rounded_pairs(hull.corners, hull.r), &"body")
	# The slope's tread at the slope's centre, tilted down toward local +z.
	var along := Vector2(p.d, h).length()
	m.frame = _at(Vector3(0, h / 2, f / 2), Basis(Vector3.RIGHT, atan2(h, p.d)))
	_tread(m, p, along, func(z: float) -> float: return 0.5 - z / along, sliding)
	if f > 0.5:
		m.frame = _at(Vector3(0, h, -p.d / 2))
		_tread(m, p, f, func(_z: float) -> float: return 1.0, false)
	m.frame = Transform3D.IDENTITY
	# The back panel fits the back face where it is narrowest, under the top edge.
	var back := Level.kicker_span(p, (h - 0.15) / h)
	if back.y - back.x > 0.6:
		m.add(Shapes.rect(back.y - back.x - 0.4, maxf(0.1, h - 0.3)), &"barrier_panel", _at(Vector3((back.x + back.y) / 2, h / 2, -((p.d + f) / 2 + PAINT)), _turn(PI)))


# A tread `length` long down local z. `share` is the height fraction (see kicker_span) of the slope at tread z, so on
# a side kicker it narrows with the solid. `marks` keeps the plate's low end clear of stripes for the < > chevrons.
static func _tread(m: Model, p: Dictionary, length: float, share: Callable, marks: bool) -> void:
	var tl := length - 0.5
	var pl := tl * 0.88
	var ml := minf(0.8, pl * 0.35) if marks else 0.0
	# Margins are a standard kicker's, shrunk in proportion where the solid is narrower.
	var edge := func(z: float, k: float) -> Vector2:
		var s := Level.kicker_span(p, share.call(z))
		var g := k * minf(1, (s.y - s.x) / Level.KICKER_W)
		return Vector2(s.x + g, s.y - g)
	var margin := 0.42
	var e0: Vector2 = edge.call(-pl / 2, margin)
	var e1: Vector2 = edge.call(pl / 2, margin)
	var r := maxf(0, minf(minf(0.35, (e0.y - e0.x) * 0.45), minf((e1.y - e1.x) * 0.45, pl * 0.45)))
	var plate := Shapes.round_poly(PackedVector2Array([Vector2(e0.x, pl / 2), Vector2(e0.y, pl / 2), Vector2(e1.y, -pl / 2), Vector2(e1.x, -pl / 2)]), r, 8)
	m.add(Shapes.patch(plate), &"slide_tread" if marks or Level.is_sliding(p) else &"tread", _at(Vector3(0, LAYER, 0), FLAT_UP))
	var sl := pl - ml - 0.1
	var n := maxi(3, roundi(sl / 0.22))
	var pitch := sl / n
	for i in n:
		var z := -pl / 2 + 0.05 + (i + 0.5) * pitch
		var cut := _corner_at(pl / 2 - absf(z) - pitch / 4, r)
		var e: Vector2 = edge.call(z, margin + 0.05)
		if e.y - e.x - 2 * cut >= 0.05:
			m.add(Shapes.rect(e.y - e.x - 2 * cut, pitch / 2), &"pale", _at(Vector3((e.x + e.y) / 2, 2 * LAYER, z), FLAT_UP))
	if marks:
		_chevrons(m, _at(Vector3(0, 2 * LAYER, pl / 2 - ml / 2), FLAT_UP), 0.42, 0.16, 0.07, 0.05)
	# A strip along each edge the whole length, slanting with a side kicker's narrowing side.
	var s0: Vector2 = edge.call(-tl / 2, 0.24)
	var s1: Vector2 = edge.call(tl / 2, 0.24)
	for k in 2:
		var dx := s1[k] - s0[k]
		m.add(Shapes.rect(0.12, Vector2(dx, tl).length()), &"plank_glow" if Level.is_sliding(p) else &"orange", _at(Vector3((s0[k] + s1[k]) / 2, 3 * LAYER, 0), _turn(atan2(dx, tl)) * FLAT_UP))


# < > in the x-y plane of `at`, their tips `tip` out from the middle and their arms reaching `a` back.
static func _chevrons(m: Model, at: Transform3D, tip: float, a: float, thick: float, over: float) -> void:
	for dir: float in [-1.0, 1.0]:
		for up: float in [1.0, -1.0]:
			m.add(Shapes.rect(a * sqrt(2.0) + over, thick), &"plank_glow", at * _at(Vector3(dir * tip - dir * a / 2, up * a / 2, 0), Basis(Vector3(0, 0, 1), -dir * up * PI / 4)))


# A low white platform with a grey ramp all round up to its flat top, the launch square in the middle of the top, a
# dark grille with an orange rim, under three hovering amber squares.
static func _jump(m: Model, p: Dictionary) -> void:
	var h := Level.JUMP_H
	var run := Level.JUMP_RUN
	var tw: float = p.w - 2 * run
	var td: float = p.d - 2 * run
	var s := Level.jump_pad_size(p)
	var rt := Level.jump_corner(p) - run
	var hull := Level.jump_hull(p)
	var half: int = hull.corners.size() / 2
	m.add(Shapes.rounded_solid(hull.corners.slice(0, half), hull.corners.slice(half), hull.r), &"body")
	var rs := _vent_round(s, s)
	var up := func(y: float) -> Transform3D: return _at(Vector3(0, h + y, 0), FLAT_UP)
	m.add(Shapes.patch(Shapes.round_rect(s + 0.3, s + 0.3, rs + 0.15)), &"body", up.call(LAYER / 2))
	m.add(Shapes.patch(Shapes.round_rect(s, s, rs)), &"tread", up.call(LAYER))
	var n := maxi(3, roundi((s - 0.12) / 0.15))
	var pitch := (s - 0.12) / n
	var dr := pitch * 0.28
	var inner := s / 2 - rs
	for i in n:
		for k in n:
			var c := Vector2(i + 0.5 - n / 2.0, k + 0.5 - n / 2.0) * pitch
			if (c.abs() - Vector2(inner, inner)).max(Vector2.ZERO).length() <= rs - 0.06 - dr:
				m.add(Shapes.patch(Shapes.circle(c, dr, 14)), &"pale", up.call(2 * LAYER))
	m.add(Shapes.flat([Shapes.round_rect(s + 0.05, s + 0.05, rs + 0.025), Shapes.round_rect(s - 0.05, s - 0.05, rs - 0.025)]), &"orange", up.call(3 * LAYER))
	# Three hovering squares, the jump's sign; the shader makes each breathe a little behind the one below, told by its uv.
	var bar := 0.06
	var ring_out := Shapes.round_rect(s + bar, s + bar, rs + bar / 2)
	var ring_in := Shapes.round_rect(s - bar, s - bar, rs - bar / 2)
	var hoop := Shapes.flat([ring_out, ring_in])
	for k in 3:
		var y := (k + 1) * Level.JUMP_REACH / 3
		for q: Array in [[hoop, &"holo", bar / 2], [hoop.turned(), &"holo", -bar / 2], [Shapes.wall(ring_out, bar), &"holo", -bar / 2], [Shapes.wall(ring_in, bar, true), &"holo", -bar / 2], [Shapes.patch(ring_in), &"holo_fill", 0.0]]:
			q[0].uv.fill(Vector2(k, 0))
			m.add(q[0], q[1], up.call(y + q[2]))
	# The four ramp faces are alike: a vent over most of each one's straight part.
	var slope := atan2(h, run)
	for k in 4:
		var b := _turn(k * PI / 2)
		var out: float = (tw if k % 2 else td) / 2 + run / 2
		m.frame = _at(b * Vector3(0, h / 2, out), b * Basis(Vector3.RIGHT, slope))
		_vent(m, maxf(0.3, ((td if k % 2 else tw) - 2 * rt) * 0.9), Vector2(h, run).length() * 0.72)
	m.frame = Transform3D.IDENTITY
	# Each corner: a light grey panel holding a white triangle outlined in dark grey, pointing up the slope, and an
	# orange arc near the foot. The fill is the outline's triangle shrunk about its incentre, so the border is even.
	var t0 := -0.06
	var tb := 0.2
	var th := 0.31
	var yb := t0 + 0.14
	var inc := (tb * th) / (tb + Vector2(tb, th).length())
	var tri := func(q: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for v: Vector2 in [Vector2(0, yb - th), Vector2(tb, yb), Vector2(-tb, yb)]:
			out.push_back(Vector2(v.x * q, yb - inc + (v.y - yb + inc) * q))
		return out
	for c: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var o := Vector2(c.x * (tw / 2 - rt), c.y * (td / 2 - rt))
		for q: Array in [
			[Shapes.round_rect(0.6, 0.46, 0.1, Vector2(0, t0)), &"pale", PAINT],
			[Shapes.round_poly(tri.call(1.0), 0.05), &"tread", PAINT + LAYER],
			[Shapes.round_poly(tri.call((inc - 0.045) / inc), 0.03), &"body", PAINT + 2 * LAYER],
			[Shapes.round_rect(0.64, 0.08, 0.04, Vector2(0, 0.29)), &"orange", PAINT],
		]:
			m.add(_corner_decal(q[0], o, c.angle(), rt, q[2]), q[1])


# Paint wrapped onto a jump pad's rounded corner, a cone round `c` whose top radius is `rt`. The outline's x runs
# across the corner, as arc length at the middle of the slope and fanning out with the radius; its y runs down the
# slope from its middle. Each triangle is split small so the paint follows the curve.
static func _corner_decal(outline: PackedVector2Array, c: Vector2, facing: float, rt: float, lift: float) -> Shapes.Surf:
	var h := Level.JUMP_H
	var run := Level.JUMP_RUN
	var a := atan2(h, run)
	var l := Vector2(h, run).length()
	var rm := rt + run / 2
	var src := Shapes.patch(outline)
	var out := Shapes.Surf.new()
	var put := func(v: Vector3) -> int:
		var th := facing + v.x / rm
		var d := l / 2 + v.y
		var rho := rt + d * cos(a)
		var n := Vector3(cos(th) * sin(a), cos(a), sin(th) * sin(a))
		return out.vert(Vector3(c.x + rho * cos(th), h - d * sin(a), c.y + rho * sin(th)) + n * lift, n)
	for i in range(0, src.idx.size(), 3):
		# The slope's plane is seen from its other side, so each triangle turns over.
		var v0 := src.pos[src.idx[i]]
		var v1 := src.pos[src.idx[i + 1]] - v0
		var v2 := src.pos[src.idx[i + 2]] - v0
		var n := maxi(1, ceili(maxf(v1.length(), maxf(v2.length(), (v2 - v1).length())) / 0.12))
		for u in n:
			for w in n - u:
				var q0: int = put.call(v0 + (v1 * u + v2 * w) / n)
				var q1: int = put.call(v0 + (v1 * (u + 1) + v2 * w) / n)
				var q2: int = put.call(v0 + (v1 * u + v2 * (w + 1)) / n)
				out.tri(q0, q1, q2)
				if w < n - u - 1:
					out.tri(q1, put.call(v0 + (v1 * (u + 1) + v2 * (w + 1)) / n), q2)
	return out


# --- Props that move ---

# A white rounded drum with a green ring near its foot and its head, and four circuit panels round its side.
static func _barrel(m: Model, r: float, h: float) -> void:
	var rr := Level.prop_round(2 * r, h, 2 * r)
	var prof := Level.barrel_profile(r, h)
	m.add(Shapes.revolve(prof.slice(0, 2), 48), &"body")
	m.add(Shapes.revolve(prof.slice(1, prof.size() - 1), 48), &"body")
	m.add(Shapes.revolve(prof.slice(prof.size() - 2), 48), &"body")
	for s: float in [-1.0, 1.0]:
		m.put(Shapes.tube_side(r + PAINT, 0.08, 48), &"plank_glow", Vector3(0, s * (h / 2 - rr - 0.08), 0))
	var ph := h - 2 * rr - 0.42
	var arc := minf(1.1, 0.5 / r)
	if ph <= 0.1:
		return
	for k in 4:
		var a := (k + 0.5) * PI / 2
		m.add(Shapes.tube_side(r + PAINT / 2, ph + 0.08, 12, a - arc / 2 - 0.06, arc + 0.12), &"hinge")
		m.add(Shapes.tube_side(r + PAINT, ph, 12, a - arc / 2, arc), &"barrel_panel")


# The gate's cube and the pushable one alike, `c` a side: a slate rounded box wearing the ribbed octagon on every side,
# the top its white, solid-bordered one, and on every face a pale rim with a green lit line just inside it.
static func _cube(m: Model, c: float) -> void:
	m.add(Shapes.rounded_box(Vector3(c, c, c), Level.prop_round(c, c, c), 3), &"cube_face")
	for q: Vector2 in [Vector2(0, 0), Vector2(PI / 2, 0), Vector2(PI, 0), Vector2(-PI / 2, 0), Vector2(0, PI / 2), Vector2(0, -PI / 2)]:
		var b := _turn(q.x, q.y)
		var at := _at(b * Vector3(0, 0, c / 2 + PAINT), b)
		if q.y < 0:
			m.add(Shapes.rect(c * 0.8, c * 0.8), &"cube_top", _at(b * Vector3(0, 0, c / 2 + PAINT - LAYER), b))
		m.add(Shapes.frame(c * 0.9, c * 0.9, c * 0.05), &"pale", at)
		m.add(Shapes.frame(c * 0.8, c * 0.8, c * 0.02), &"plank_glow", at)


# A tiled board `t` thick with a green rim on both faces, about its centre.
static func _tilting_board(m: Model, w: float, t: float, d: float) -> void:
	m.add(Shapes.rounded_box(Vector3(w, t, d), t / 2 - 0.01, 4, PlatformMesh.TILE), &"plank")
	for x: float in [-PI / 2, PI / 2]:
		var b := Basis(Vector3.RIGHT, x)
		m.add(Shapes.frame(w - 0.2, d - 0.2, 0.1), &"plank_glow", _at(b * Vector3(0, 0, t / 2 + PAINT), b))


# A cylinder lying along x.
static func _axle(m: Model, r: float, length: float, sides: int, mat: StringName, at: Vector3) -> void:
	m.add(Shapes.cylinder(r, length, sides), mat, _at(at, Basis(Vector3(0, 0, 1), PI / 2)))


# Hanging bridge: each plank is a tiled slat with a green light strip round its rim and a hinge barrel across its near
# end, so a barrel sits in every gap; the far anchor carries the last one, and each end a pair of mount lugs.
static func _bridge(node: PieceNode, p: Dictionary) -> void:
	var chain := Level.bridge_chain(p)
	var t := Level.BRIDGE_PLANK_T
	var w: float = p.w
	var br: Dictionary = Level.BRIDGE_BARREL
	var length: float = chain.planks[0].len
	var plank := _model("bridge plank %s %s" % [w, length], func(m: Model) -> void:
		m.add(Shapes.rounded_box(Vector3(w, t, length), 0.04, 2, PlatformMesh.TILE), &"plank")
		m.add(Shapes.frame(w - 0.08, length - 0.08, 0.1), &"plank_glow", _at(Vector3(0, t / 2 + PAINT, 0), FLAT_UP))
		_axle(m, br.r, w - 2 * br.inset, 24, &"hinge", Vector3(0, 0, chain.seg / 2)))
	for pl: Dictionary in chain.planks:
		node.part(_at(pl.at, Basis(Vector3.RIGHT, deg_to_rad(pl.tilt))), plank)
	Model.hang(node, _model(_look(p, ["w", "d"]), func(m: Model) -> void:
		var lug: Dictionary = Level.BRIDGE_LUG
		_axle(m, br.r, w - 2 * br.inset, 24, &"hinge", chain.hinges[-1])
		for i in 2:
			var h: Vector3 = chain.hinges[-i]
			for x: float in [w / 2 - lug.x, -(w / 2 - lug.x)]:
				m.put(Shapes.rounded_box(Vector3(lug.w, lug.h, lug.d), lug.r, 2), &"hinge", h + Vector3(x, 0, (1 if i == 0 else -1) * lug.z))))


# Knock-down plank: a tall tiled panel with a green rim on both faces, on a hinge barrel through its base that turns in
# a lit yoke at each side, or a wall bracket for a side plank.
static func _plank(node: PieceNode, p: Dictionary) -> void:
	var w: float = p.w
	var h: float = p.h
	var t := Level.PLANK_T
	var pose := Level.plank_pose(p)
	node.part(_at(pose.at, Basis(Vector3.RIGHT, -deg_to_rad(pose.tilt))), _model(_look(p, ["w", "h"]), func(m: Model) -> void:
		m.add(Shapes.rounded_box(Vector3(w, h, t), t / 2 - 0.01, 4, PlatformMesh.TILE), &"plank")
		for yaw: float in [0.0, PI]:
			m.add(Shapes.frame(w - 0.3, h - 0.3, 0.1), &"plank_glow", _at(_turn(yaw) * Vector3(0, 0, t / 2 + PAINT), _turn(yaw)))
		_axle(m, t / 2, w + 2 * Level.PLANK_BARREL, 16, &"body", Vector3(0, -h / 2, 0))))
	# A green band runs round a wall bracket near its top and bottom, round a yoke near its top.
	Model.hang(node, _model("mounts " + _look(p, ["w", "side", "base"]), func(m: Model) -> void:
		for q in Level.plank_mounts(p):
			var size: Vector3 = q.size
			m.put(Shapes.rounded_box(size, Level.PLANK_MOUNT_R, 2), &"body", q.at)
			for y: float in ([size.y / 2 - 0.08, 0.08 - size.y / 2] if p.get("side", false) or p.get("base", 0.0) else [size.y / 2 - 0.06]):
				m.put(Shapes.box(Vector3(size.x + 0.008, 0.04, size.z + 0.008)), &"plank_glow", q.at + Vector3(0, y, 0))))


# Seesaw: a tiled board on an axle between two rounded white posts with a dark slotted face and a lit cap. The board is
# thinner than the axle, so the axle shows only as a stub from each post into the board's edge.
static func _seesaw(node: PieceNode, p: Dictionary, editor: bool) -> void:
	var w: float = p.w
	node.part(_at(Vector3(0, p.h, 0), Basis(Vector3.RIGHT, deg_to_rad(Level.seesaw_tilt(p)))), _model("seesaw board " + _look(p, ["w", "d"]), _tilting_board.bind(w, Level.SEESAW_T, p.d)))
	Model.hang(node, _model("seesaw posts " + _look(p, ["w", "h"]), func(m: Model) -> void:
		var stub: Dictionary = Level.SEESAW_STUB
		var h := Level.seesaw_post_h(p)
		var pw := Level.SEESAW_POST_W
		var pd := Level.SEESAW_POST_D
		var r := Level.SEESAW_POST_R
		for side: float in [1.0, -1.0]:
			_axle(m, stub.r, stub.l, 24, &"hinge", Vector3(side * (w / 2 + stub.l / 2 - stub.into), p.h, 0))
			var x := side * (w / 2 + pw / 2 + 0.05)
			m.put(Shapes.rounded_box(Vector3(pw, h, pd), r), &"body", Vector3(x, h / 2, 0))
			var b := _turn(side * PI / 2)
			m.add(Shapes.rect(pd * 0.5, h - 0.6), &"hinge", _at(Vector3(x + side * (pw / 2 + PAINT * 0.6), h / 2 - 0.05, 0), b))
			for z: float in [-0.08, 0.08]:
				m.add(Shapes.rect(0.06, h - 0.8), &"top", _at(Vector3(x + side * (pw / 2 + PAINT), h / 2 - 0.05, z), b))
			m.add(Shapes.rect(pw - 2 * r, pd - 2 * r), &"glow", _at(Vector3(x, h + PAINT, 0), FLAT_UP))))
	# A one-way seesaw's dipping end, marked by an arrow pointing down over it.
	if editor and p.has("dips"):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.3
		cone.bottom_radius = 0
		cone.height = 0.6
		cone.radial_segments = 12
		cone.material = Mats.of(&"start_wire")
		_guide(node, cone, Vector3(0, p.h + 1.2, (1 if p.dips == "+z" else -1) * p.d / 2 - 0.6))


# Stool: a white block with a green ring round its base and a circuit board inset in its top. The two faces it is
# pushed on (square to its slide) carry a tall screen with ^ v chevrons; the two it slides past carry a screen with
# < > chevrons between two dark slots.
static func _stool(node: PieceNode, p: Dictionary, editor: bool) -> void:
	var slide := Level.stool_slide(p)
	var way := Vector3(0, 0, 1) if Level.stool_along_z(p) else Vector3(1, 0, 0)
	if editor:
		_track(node, Vector3(p.w, p.h, p.d), way * slide.lo, way * slide.hi)
	node.part(_at(way * slide.at + Vector3(0, p.h / 2 + 0.02, 0)), _model(_look(p, ["w", "h", "d", "slide"]), _stool_body.bind(p)))


static func _stool_body(m: Model, p: Dictionary) -> void:
	var w: float = p.w
	var h: float = p.h
	var d: float = p.d
	var r := Level.prop_round(w, h, d)
	m.add(Shapes.rounded_box(Vector3(w, h, d), r, 3), &"body")
	m.add(Shapes.rect(w - 0.2, d - 0.2), &"stool_top", _at(Vector3(0, h / 2 + PAINT, 0), FLAT_UP))
	for q: Array in [[PI / 2, w, d, false], [-PI / 2, w, d, false], [0.0, d, w, true], [PI, d, w, true]]:
		var b := _turn(q[0])
		var fw: float = q[2]
		m.add(Shapes.rect(fw - 2 * r, 0.1), &"plank_glow", _at(b * Vector3(0, -h / 2 + r + 0.06, q[1] / 2 + PAINT), b))
		var face := func(x: float, z: float) -> Transform3D: return _at(b * Vector3(x, h * 0.06, q[1] / 2 + z), b)
		if q[3] == Level.stool_along_z(p):
			var ew := minf(fw * 0.5, 0.6)
			var eh := minf(h * 0.6, 0.8)
			m.add(Shapes.patch(Shapes.round_rect(ew, eh, 0.04)), &"screen", face.call(0.0, 0.002))
			_stool_marks(m, face.call(0.0, PAINT) * _at(Vector3.ZERO, Basis(Vector3(0, 0, 1), PI / 2)), eh * 0.3)
		else:
			var sw := minf(fw * 0.36, 0.9)
			var sh := minf(h * 0.4, 0.6)
			m.add(Shapes.patch(Shapes.round_rect(sw, sh, 0.04)), &"screen", face.call(0.0, 0.002))
			_stool_marks(m, face.call(0.0, PAINT), sw * 0.36)
			for x: float in [sw / 2 + 0.16, -(sw / 2 + 0.16)]:
				m.add(Shapes.patch(Shapes.round_rect(0.12, sh * 0.85, 0.03)), &"hinge", face.call(x, 0.002))
				m.add(Shapes.rect(0.04, sh * 0.5), &"top", face.call(x, PAINT))


# Sized from the tips' distance, so a pair always keeps a clear gap and never reads as a diamond.
static func _stool_marks(m: Model, at: Transform3D, tip: float) -> void:
	var a := minf(0.13, tip * 0.4)
	var t := minf(0.045, a * 0.4)
	_chevrons(m, at, tip, a, t, t * 0.7)


# A capsule lying across its track, wrapped tip to tip in its own picture, starting where its schedule has it at time 0.
static func _bean(node: PieceNode, p: Dictionary, editor: bool) -> void:
	var track := Level.BeanTrack.new(p)
	var inv := node.transform.affine_inverse()
	if editor and track.pts.size() > 1:
		var down := Vector3(0, Level.BEAN_R + Level.BEAN_LIFT - 0.05, 0)
		_line(node, &"route", inv * Transform3D(Basis.IDENTITY, -down) * track.pts)
	var r: float = p.r
	var length: float = p.len
	var key := _look(p, ["r", "len"])
	if not _models.has(key):
		var prof := PackedVector2Array()
		for s: float in [-1.0, 1.0]:
			for k in 13:
				var a := (k / 12.0 - (1 if s < 0 else 0)) * PI / 2
				prof.push_back(Vector2(r * cos(a) if absf(a) < PI / 2 - 1e-6 else 0.0, s * (length / 2 - r) + r * sin(a)))
		var surf := Shapes.revolve(prof, 48)
		for i in surf.uv.size():
			surf.uv[i].y = 0.5 - surf.pos[i].y / length
		var m := Model.new()
		m.add(surf, &"body")
		var made := m.meshes()
		made[0].surface_set_material(0, Mats.bean(r, length))
		_models[key] = made
	node.part(inv * track.at(0), _models[key])


# --- Rails, fences, tubes and gates ---

static func _tris(m: Model, t: Geo.Tris, mat: StringName) -> void:
	m.add(Shapes.smooth(t), mat)


# `rings` with `cut` of their length taken off each end.
static func _trim(rings: Array[Geo.Ring], cut: float) -> Array[Geo.Ring]:
	var out: Array[Geo.Ring] = []
	var at := PackedFloat64Array([0.0])
	for i in range(1, rings.size()):
		at.push_back(at[i - 1] + rings[i].c.distance_to(rings[i - 1].c))
	var total := at[-1]
	if total <= 2 * cut:
		return out
	# The ring `t` along the line, between the samples either side of it.
	var ring_at := func(t: float) -> Geo.Ring:
		var i := 1
		while i < at.size() - 1 and at[i] < t:
			i += 1
		var l := at[i] - at[i - 1]
		return Geo.Ring.new(rings[i - 1].c.lerp(rings[i].c, (t - at[i - 1]) / (l if l > 0 else 1.0)), rings[i].d, rings[i].d)
	out.append(ring_at.call(cut))
	for i in rings.size():
		if at[i] > cut and at[i] < total - cut:
			out.append(rings[i])
	out.append(ring_at.call(total - cut))
	return out


# A fence's rail, and a light strip along its right-hand side (its inside, for one running clockwise round a
# platform), stopping short of the turn-downs.
static func _fence(m: Model, p: Dictionary) -> void:
	var rings := Level.fence_rings(p)
	if rings.size() < 2:
		return
	_tris(m, Geo.rail_sweep(rings, 0, Level.RAIL_R, 16, 0), &"rail")
	var top := _trim(Level.tube_rings(p, Level.FENCE_RAIL_Y), 0.25)
	if top.size() > 1:
		_tris(m, Geo.rail_sweep(top, Level.RAIL_R + PAINT - 0.025, 0.025, 6, 0), &"stripe")


# Each rail swept along the shared rings with a light strip down its outer side, a single rail's closed end rounded off.
static func _rails(m: Model, p: Dictionary, level: Dictionary) -> void:
	var got := Level.rails_lines(p, Level.rails_rings(p, level))
	for line: Dictionary in got.lines:
		var off: float = line.off
		_tris(m, Geo.rail_sweep(line.rings, off, Level.RAIL_R, 16, 0), &"rail")
		# A joined line's outside is on its right-hand side (Geo.rails_loop).
		for side: float in ([-1.0, 1.0] if p.lines == 1 else [-1.0] if off == 0 else [signf(off)]):
			_tris(m, Geo.rail_sweep(line.rings, off + side * Level.RAIL_R * 0.85, 0.022, 6, 0), &"stripe")
	for c: Vector3 in got.caps:
		m.put(Shapes.ball(Level.RAIL_R, 16, 8), &"rail", c)


# One glass skin, the bore the ball rolls in, on the physics' own facets, with a ring of rail round each mouth.
static func _tube(m: Model, p: Dictionary) -> void:
	var rings := Level.tube_rings(p)
	if rings.size() < 2:
		return
	var skin := Shapes.smooth(Geo.sweep_tube(rings, Level.TUBE_R, true, Level.TUBE_SKIN_SIDES))
	m.add(skin, &"tube")
	m.add(skin, &"shade")
	_rail_ring(m, rings[0])
	_rail_ring(m, rings[-1])


# A ring of rail round a tube's mouth, or a hoop, with the rails' light strip round its outside.
static func _rail_ring(m: Model, at: Geo.Ring) -> void:
	_tris(m, Geo.ring_mesh(at.c, at.d, Level.RING_R, Level.RING_T, Level.RING_SIDES, Level.RING_SEGMENTS), &"rail")
	_tris(m, Geo.ring_mesh(at.c, at.d, Level.RING_R + Level.RING_T * 0.85, 0.022, 6, Level.RING_SEGMENTS), &"stripe")


# Gate: two white arches, each leg wearing a support's trim, its slot facing the platform, and each beam a row of
# circuit boards front and back. A rail joins the beams; the chain's links and the cube hang from it.
static func _gate(node: PieceNode, p: Dictionary) -> void:
	var hang := Level.gate_hang(p)
	Model.hang(node, _model(_look(p, ["w", "d", "h"]), _gate_frame.bind(p)))
	var link := _model("link", func(m: Model) -> void:
		var l: Dictionary = Level.GATE_LINK
		var rings: Array[Geo.Ring] = []
		for k in 65:
			var a := TAU * k / 64
			# A "0" in the x-y plane, long along y.
			var d := Vector3(-sin(a), cos(a), 0)
			rings.append(Geo.Ring.new(Vector3(l.r * cos(a), l.r * sin(a) + l.straight * (1 if k <= 32 else -1), 0), d, d))
			if k == 32 or k == 64:
				rings.append(Geo.Ring.new(Vector3(l.r * cos(a), -rings[-1].c.y, 0), d, d))
		m.add(Shapes.smooth(Geo.sweep_tube(rings, l.t, false, 10)), &"body"))
	var ys := Level.gate_links(p)
	for k in ys.size():
		var part := node.part(_at(Vector3(0, hang.pivot + ys[k], 0)), [])
		var turned := Node3D.new()
		turned.rotation.y = (k % 2) * PI / 2
		Model.hang(turned, link)
		part.add_child(turned)
	node.part(_at(Vector3(0, hang.cube, 0)), _model("cube", _cube.bind(Level.GATE_CUBE)))


static func _gate_frame(m: Model, p: Dictionary) -> void:
	var b := Level.GATE_ROUND
	var w := Level.SUPPORT_W
	var d := Level.SUPPORT_D
	var strip := Level.gate_strip(p, b)
	var outline := strip[0].duplicate()
	for i in range(strip[1].size() - 1, -1, -1):
		outline.push_back(strip[1][i])
	var arch := Shapes.bar(outline, w - 2 * b, b)
	var xi: float = p.w / 2 + Level.GATE_GAP
	var cx := xi - Level.GATE_CORNER
	var gap := 0.25
	var n := maxi(1, roundi(cx))
	var pw := (2 * cx - gap * (n + 1)) / n
	for z: float in [p.d / 2, -p.d / 2]:
		var home := _at(Vector3(0, 0, z))
		m.frame = home
		m.add(arch, &"body")
		for yaw: float in [0.0, PI]:
			for k in n:
				m.add(Shapes.rect(pw, d * 0.6), &"barrier_panel", _at(_turn(yaw) * Vector3(-cx + gap + pw / 2 + k * (pw + gap), 0, w / 2 + PAINT) + Vector3(0, p.h - d / 2, 0), _turn(yaw)))
		for side: float in [1.0, -1.0]:
			m.frame = home * _at(Vector3(side * (xi + d / 2), 0, 0), _turn(side * PI / 2))
			_support_trim(m, Level.gate_leg_top(p), Level.GATE_BEND_R)
	m.frame = Transform3D.IDENTITY
	m.add(Shapes.cylinder(Level.RAIL_R, p.d, 24), &"rail", _at(Vector3(0, Level.gate_hang(p).pivot, 0), Basis(Vector3.RIGHT, PI / 2)))


# --- What only the editor shows ---

static func _guide(node: Node3D, mesh: Mesh, at := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(m)


static func _lines(mat: StringName, pts: PackedVector3Array, strip := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP if strip else Mesh.PRIMITIVE_LINES, arrays)
	out.surface_set_material(0, Mats.of(mat))
	return out


static func _line(node: Node3D, mat: StringName, pts: PackedVector3Array) -> void:
	_guide(node, _lines(mat, pts, true))


# The twelve edges of a box, as pairs of points.
static func box_edges(size: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for axis in 3:
		for k in 4:
			var v := -size / 2
			v[(axis + 1) % 3] *= -1 if k & 1 else 1
			v[(axis + 2) % 3] *= -1 if k & 2 else 1
			out.push_back(v)
			v[axis] *= -1
			out.push_back(v)
	return out


# A slider's block outlined at both ends of its track, and the line between them.
static func _track(node: Node3D, size: Vector3, lo: Vector3, hi: Vector3) -> void:
	var edges := _lines(&"route", box_edges(size))
	for v: Vector3 in [lo, hi]:
		_guide(node, edges, v + Vector3(0, size.y / 2 + 0.02, 0))
	_line(node, &"route", PackedVector3Array([lo + Vector3(0, 0.05, 0), hi + Vector3(0, 0.05, 0)]))


# The platform outlined at each stop and a line along its route, closing back to the start for a loop.
static func _route(node: Node3D, p: Dictionary) -> void:
	var edges := _lines(&"route", box_edges(Vector3(p.w, Level.PLATFORM_THICKNESS, p.d)))
	var up := Vector3(0, 0.05, 0)
	var line := PackedVector3Array([up])
	for s: Dictionary in p.move.stops:
		var v := Vector3(s.x, s.y, s.z)
		_guide(node, edges, v - Vector3(0, Level.PLATFORM_THICKNESS / 2, 0))
		line.push_back(v + up)
	if p.move.loop == "loop":
		line.push_back(up)
	_line(node, &"route", line)


# In play a hole draws nothing itself, so this is what gets clicked.
static func _hole(node: Node3D, p: Dictionary) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(p.w, p.d)
	plane.material = Mats.of(&"hole")
	var up := Vector3(0, 0.03, 0)
	_guide(node, plane, up)
	var line := PackedVector3Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		line.push_back(Vector3(c.x * p.w / 2, 0, c.y * p.d / 2) + up)
	_line(node, &"hole_line", line)


# Where the ball starts, as a wire ball.
static func _wire_ball(node: Node3D, at: Vector3) -> void:
	var s := Shapes.ball(Level.BALL_RADIUS, 12, 8)
	var pts := PackedVector3Array()
	for i in range(0, s.idx.size(), 3):
		for k in 3:
			pts.push_back(s.pos[s.idx[i + k]])
			pts.push_back(s.pos[s.idx[i + (k + 1) % 3]])
	_guide(node, _lines(&"start_wire", pts), at)
