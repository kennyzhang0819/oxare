class_name Sim
extends RefCounted
# The physics of a level, straight on the physics server with no nodes, so it runs headless and several at once.
# The engine does the stepping: call tick() once every physics frame. docs/godot.md says how it is matched to the
# web version's feel and which numbers came from there.

const STEP := 1.0 / 120
const PLANK_MASS := 0.08
const PLANK_DAMPING := 0.4
const KNOCK_PLANK_MASS := 0.1
const SEESAW_MASS := 0.5
const BOARD_MASS := 0.15
const STOOL_LIFT := 0.02
# Seconds after the ball last touched a slider before it is slowed: the ball bounces on and off what it pushes.
const SLIDE_GRACE := 0.3
const PROP_MASS := 0.2
const PROP_FRICTION := 0.35
const PROP_BOUNCE := 0.1
const BEAN_FRICTION := 0.3
const BEAN_KICK := 0.5
const GATE_LINK_MASS := 0.02
const GATE_CUBE_MASS := 0.5
const GATE_CUBE_DRAG := 1.0
const RAILS_SIDES := 24

# Collision layers, and what each meets. The table is symmetric: a pair either pushes both ways or not at all.
enum { BALL = 1, FLOOR = 2, SOLID = 4, PROP = 8, BRIDGE = 16, SLIDER = 32, BAR = 64, LINK = 128, TOP_LINK = 256, CUBE = 512 }
const MEETS := {
	BALL: 1023,
	FLOOR: BALL | PROP | LINK | TOP_LINK | CUBE,
	SOLID: BALL | PROP | SLIDER | LINK | TOP_LINK | CUBE,
	PROP: 1023,
	# Bridge planks meet only what moves, so an end a hair inside a platform can't jitter the chain.
	BRIDGE: BALL | PROP | SLIDER | LINK | TOP_LINK | CUBE,
	# A sliding kicker's wedge reaches below the surface it stands on.
	SLIDER: 1023 & ~FLOOR,
	# The top link hangs round the bar, and each link hangs in the next, the cube in the last.
	BAR: BALL | PROP | SLIDER | LINK | CUBE,
	LINK: 1023 & ~(LINK | TOP_LINK | CUBE),
	TOP_LINK: 1023 & ~(LINK | TOP_LINK | CUBE | BAR),
	CUBE: 1023 & ~(LINK | TOP_LINK),
}


# A body the scene draws or the step reads: its piece's index and its live state.
class Part:
	var index: int
	var rid: RID
	var state: PhysicsDirectBodyState3D
	# Waiting to be touched before it falls (`freeze`).
	var frozen := false
	# Where it was before the latest step: a frame is drawn part way from there to `at`.
	var was: Transform3D

	var at: Transform3D:
		get: return state.transform


class MoverPart:
	var index: int
	var route: Level.Route
	# One kinematic body per friction: the platform itself, and whatever rides it.
	var bodies := {}


class BeanPart:
	extends Part
	var track: Level.BeanTrack
	var velocity: Vector3


class Tube:
	var centre: PackedVector3Array
	var chord: Vector2
	var box: AABB


class Jump:
	var piece: Dictionary
	var inverse: Transform3D
	var up: Vector3
	var half: float
	var route: Level.Route


class Carried:
	var rid: RID
	var home: Transform3D
	var route: Level.Route
	# Set for a frozen prop: it is carried only while it waits.
	var part: Part


var level: Dictionary
# Stops the clock: the engine steps no body of this level meanwhile.
var paused := false:
	set(on):
		paused = on
		PhysicsServer3D.space_set_active(space, not on)
# The dials it is played with: the game's live ones, unless a check brings its own.
var dials: Tuning
var space: RID
var ball: Part
var spawn: Vector3
var respawn_y: float
# Seconds of play stepped so far: the clock moving platforms and beans run their schedules on.
var time := 0.0
# How far every treadmill's rod tops have run along it so far.
var belt_travel := 0.0
var movers: Array[MoverPart] = []
# Piece index to the mover carrying it.
var riders := {}
var crates: Array[Part] = []
# Planks, seesaws, boards, stools, sliding kickers and beans: one body each, drawn by its piece's moving part.
var planks: Array[Part] = []
# Per bridge or gate, by piece index: its planks in chain order, or its links and then its cube.
var bridges := {}
# Per spinner, by piece index: its bar's angle.
var spinners := {}
# Every collider as (shape, body, local transform), for the editor's hitbox view.
var shapes: Array[Array] = []

# Every part with a body of its own.
var _parts: Array[Part] = []
var _bodies: Array[RID] = []
var _joints: Array[RID] = []
var _fixed_bodies := {}
var _query := PhysicsRayQueryParameters3D.new()
var _riding: MoverPart
var _rolled := Transform3D.IDENTITY
var _is_rolled := false
var _carried: Array[Carried] = []
var _crate_homes: Array[Transform3D] = []
var _spinner_bodies := {}
var _beans: Array[BeanPart] = []
var _tubes: Array[Tube] = []
var _jumps: Array[Jump] = []
# Centre transforms, y up their own axis.
var _bumpers: Array[Transform3D] = []
var _magnets: Array[Transform3D] = []
# Bodies whose big face the ball can cling to, by that face's normal; treadmill parts by the way they carry, and
# their rods' turn at a belt speed of 1.
var _walls := {}
var _belts := {}
var _belt_turns := {}
var _belt_speed := NAN
var _sliders: Array[Part] = []
var _last_pushed := {}
var _gate_cubes: Array[Part] = []
var _v0: Vector3
var _pending := false


# `from`, a point on a surface, overrides the start pad: the ball starts and respawns resting there.
func _init(on_level: Dictionary, from: Variant = null, with: Tuning = Tuning.t) -> void:
	level = on_level
	dials = with
	space = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(space, true)
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_LINEAR_DAMP, 0.0)
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_ANGULAR_DAMP, 0.0)
	_set_gravity()
	respawn_y = Level.respawn_y(level)
	_add_floor(FloorMesh.new(level), Transform3D.IDENTITY, FLOOR)
	_add_movers()
	for i in level.pieces.size():
		_add_fixed(i, level.pieces[i])
	for i in level.pieces.size():
		_add_moving(i, level.pieces[i])
	_riding = null
	_is_rolled = false
	var start := Level.start_of(level)
	var pad := Level.origin_of(start)
	spawn = from + Vector3(0, Level.BALL_RADIUS + 0.05, 0) if from != null else pad + Vector3(0, Level.START_PAD_REST + 0.3, 0)
	var sphere := SphereShape3D.new()
	sphere.radius = Level.BALL_RADIUS
	ball = _dynamic(-1, Transform3D(Basis.IDENTITY, spawn), BALL, 1.0, 1.0, 0.05)
	_shape(ball.rid, sphere)
	PhysicsServer3D.body_set_max_contacts_reported(ball.rid, 32)
	_query.exclude = [ball.rid]
	for p in _parts:
		p.was = p.at


# Frees every body; the sim is no use afterwards.
func free_world() -> void:
	for j in _joints:
		PhysicsServer3D.free_rid(j)
	for b in _bodies:
		PhysicsServer3D.free_rid(b)
	PhysicsServer3D.free_rid(space)
	_joints.clear()
	_bodies.clear()
	shapes.clear()


# --- Shapes and bodies ---

static func _box(size: Vector3, r := 0.0) -> Shape3D:
	var s := BoxShape3D.new()
	s.size = size
	s.margin = r
	return s


static func _hull(points: PackedVector3Array, r := 0.0) -> Shape3D:
	var s := ConvexPolygonShape3D.new()
	s.points = points
	s.margin = r
	return s


static func _cylinder(r: float, h: float, edge := 0.0) -> Shape3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	s.margin = edge
	return s


static func _capsule(r: float, length: float) -> Shape3D:
	var s := CapsuleShape3D.new()
	s.radius = r
	s.height = maxf(length, 2 * r)
	return s


static func _mesh(t: Geo.Tris) -> Shape3D:
	var s := ConcavePolygonShape3D.new()
	s.set_faces(t.soup())
	return s


# A cylinder's or capsule's basis with its own axis (y) along `d`.
static func _along(d: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, d)) if d.y > -0.999999 else Basis(Vector3.RIGHT, PI)


func _shape(body: RID, shape: Shape3D, at := Transform3D.IDENTITY) -> void:
	PhysicsServer3D.body_add_shape(body, shape.get_rid(), at)
	shapes.append([shape, body, at])


func _body(mode: PhysicsServer3D.BodyMode, at: Transform3D, layer: int, friction: float, bounce := 0.0) -> RID:
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, mode)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, at)
	PhysicsServer3D.body_set_collision_layer(b, layer)
	PhysicsServer3D.body_set_collision_mask(b, MEETS[layer])
	# The web version averages a pair's friction and bounce; Godot takes the lower friction and adds the bounce.
	# Against a ball of friction 1 these give the same number.
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, (1 + friction) / 2)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, bounce / 2)
	PhysicsServer3D.body_set_space(b, space)
	_bodies.append(b)
	return b


func _part(index: int, body: RID) -> Part:
	var p := Part.new()
	p.index = index
	p.rid = body
	p.state = PhysicsServer3D.body_get_direct_state(body)
	_parts.append(p)
	return p


# A free body. Props never sleep: one that did would hang in the air when what it rests on moves away.
func _dynamic(index: int, at: Transform3D, layer: int, mass: float, friction: float, bounce: float, linear_damp := 0.0, angular_damp := 0.0, frozen := false) -> Part:
	var b := _body(PhysicsServer3D.BODY_MODE_KINEMATIC if frozen else PhysicsServer3D.BODY_MODE_RIGID, at, layer, friction, bounce)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_MASS, mass)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP_MODE, PhysicsServer3D.BODY_DAMP_MODE_REPLACE)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP_MODE, PhysicsServer3D.BODY_DAMP_MODE_REPLACE)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, linear_damp)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, angular_damp)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_CAN_SLEEP, false)
	PhysicsServer3D.body_set_enable_continuous_collision_detection(b, true)
	var p := _part(index, b)
	p.frozen = frozen
	if frozen:
		PhysicsServer3D.body_set_max_contacts_reported(b, 4)
	return p


# The web version weighs a rounded box by its unrounded core, so these are its inertias, not the shape's.
func _box_inertia(p: Part, mass: float, half: Vector3) -> void:
	var q := half * half
	PhysicsServer3D.body_set_param(p.rid, PhysicsServer3D.BODY_PARAM_INERTIA, Vector3(q.y + q.z, q.x + q.z, q.x + q.y) * (mass / 3))


# A collider that stays where it is, or moves with the platform its piece stands on.
func _fixed(shape: Shape3D, at: Transform3D, friction := 1.0, layer := SOLID) -> void:
	if _is_rolled:
		at = _rolled * at
	if _riding:
		_shape(_mover_body(_riding, friction), shape, Transform3D(at.basis, at.origin - _riding.route.home))
		return
	var key := Vector2i(layer, roundi(friction * 100))
	if not _fixed_bodies.has(key):
		_fixed_bodies[key] = _body(PhysicsServer3D.BODY_MODE_STATIC, Transform3D.IDENTITY, layer, friction)
	_shape(_fixed_bodies[key], shape, at)


func _mover_body(m: MoverPart, friction: float) -> RID:
	if not m.bodies.has(friction):
		m.bodies[friction] = _body(PhysicsServer3D.BODY_MODE_KINEMATIC, Transform3D(Basis.IDENTITY, m.route.at(0)), SOLID, friction)
	return m.bodies[friction]


# Where a hinged or sliding part hangs from: still, or carried with its platform.
func _anchor(index: int, at: Transform3D, friction := 1.0) -> RID:
	var m: MoverPart = riders.get(index)
	if m == null:
		return _body(PhysicsServer3D.BODY_MODE_STATIC, at, SOLID, friction)
	var b := _body(PhysicsServer3D.BODY_MODE_KINEMATIC, _shifted(index, at), SOLID, friction)
	_carry(b, at, m)
	return b


func _carry(body: RID, home: Transform3D, m: MoverPart, part: Part = null) -> void:
	var c := Carried.new()
	c.rid = body
	c.home = home
	c.route = m.route
	c.part = part
	_carried.append(c)


# Where a riding piece's free bodies start: an `offset` starts its platform part way along.
func _shifted(index: int, at: Transform3D) -> Transform3D:
	var m: MoverPart = riders.get(index)
	return at if m == null else Transform3D(at.basis, at.origin + m.route.shift(0))


func _joint() -> RID:
	var j := PhysicsServer3D.joint_create()
	_joints.append(j)
	return j


# Lets a jointed pair pass through each other. Only takes once the joint has been given its bodies.
static func _uncollide(joint: RID) -> void:
	PhysicsServer3D.joint_disable_collisions_between_bodies(joint, true)


# A hinge turning about local x of both frames.
func _hinge(a: RID, at_a: Transform3D, b: RID, at_b: Transform3D) -> RID:
	var x_to_z := Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)))
	var j := _joint()
	PhysicsServer3D.joint_make_hinge(j, a, at_a * x_to_z, b, at_b * x_to_z)
	_uncollide(j)
	return j


# A joint free only along and about the axes given, as `slides` and `turns` (0 x, 1 y, 2 z) of the two frames.
func _joint_6dof(a: RID, at_a: Transform3D, b: RID, at_b: Transform3D, slides: Array, turns: Array) -> RID:
	var j := _joint()
	PhysicsServer3D.joint_make_generic_6dof(j, a, at_a, b, at_b)
	_uncollide(j)
	# Made on the server every axis starts free: holding one is a limit of nothing either way.
	for k in 3:
		PhysicsServer3D.generic_6dof_joint_set_flag(j, k, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_LINEAR_LIMIT, not k in slides)
		PhysicsServer3D.generic_6dof_joint_set_flag(j, k, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_ANGULAR_LIMIT, not k in turns)
	return j


# --- Building the level ---

func _set_gravity() -> void:
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, dials.gravity)


# A welded floor, or a turned slab's own: its top, its sides and underside, and the solids under it.
func _add_floor(f: FloorMesh, at: Transform3D, layer: int, bend := Callable()) -> void:
	if bend.is_valid():
		for t: Geo.Tris in [f.top, f.under]:
			for i in t.pos.size():
				t.pos[i] = bend.call(t.pos[i])
	if not f.top.idx.is_empty():
		_fixed(_mesh(f.top), at, 1.0, layer)
		_fixed(_mesh(f.under), at, 0.6, layer)
	for pts in f.solids:
		if bend.is_valid():
			for i in pts.size():
				pts[i] = bend.call(pts[i])
		_fixed(_hull(pts), at, 0.6, layer)


# A level slab's rounded body as one hull.
static func _slab_hull(p: Dictionary) -> Shape3D:
	var m := PlatformMesh.new(p.w, p.d)
	var pts := PackedVector3Array()
	var seen := {}
	for i in m.tris[PlatformMesh.LIP]:
		if not seen.has(i):
			seen[i] = true
			pts.push_back(m.pos[i])
	return _hull(pts)


func _add_movers() -> void:
	var of := {}
	for i in level.pieces.size():
		var p: Dictionary = level.pieces[i]
		if not Level.is_moving(p):
			continue
		var m := MoverPart.new()
		m.index = i
		m.route = Level.Route.new(p)
		var turn := Level.turn_basis(p.rot, p.tilt, p.get("roll", 0.0))
		var b := _mover_body(m, 1.0)
		_shape(b, _slab_hull(p), Transform3D(turn))
		_walls[b] = turn.y
		movers.append(m)
		of[i] = m
	var on := Level.riders(level)
	for i: int in on:
		riders[i] = of[on[i]]


func _add_fixed(i: int, p: Dictionary) -> void:
	var o := Level.origin_of(p)
	var yaw := Level.yaw_basis(Level.piece_rot(p))
	var place := Transform3D(yaw, o)
	_riding = riders.get(i)
	_is_rolled = Level.piece_roll(p) != 0 or Level.piece_tilt(p) != 0
	if _is_rolled:
		var turn := Level.turn_basis(Level.piece_rot(p), Level.piece_tilt(p), Level.piece_roll(p)) * yaw.inverse()
		_rolled = Transform3D(turn, o - turn * o)
	if Level.is_tilted(p) and not Level.is_moving(p):
		_add_turned(p)
		return
	if Level.is_belt(p):
		_add_belt(p, place)
	for b in Level.piece_boxes(p):
		_fixed(_box(b.size, b.r), place * Transform3D(Basis.IDENTITY, b.at))
	for c in Level.piece_cylinders(p):
		_fixed(_cylinder(c.r, c.h), place * Transform3D(Basis.IDENTITY, Vector3(c.x, c.y0 + c.h / 2, 0)))
	match p.type:
		"support":
			for pts in Level.support_hulls(p):
				_fixed(_hull(pts), place)
			for pts in Level.support_ear_hulls(p):
				_fixed(_hull(Geo.rounded_cloud(pts, Level.PILLAR_EAR.r, 8, 4)), place)
		"gate":
			for pts in Level.gate_hulls(p):
				_fixed(_hull(Geo.rounded_cloud(pts, Level.GATE_ROUND, 8, 4)), place, 0.6)
			for pts in Level.gate_ear_hulls(p):
				_fixed(_hull(Geo.rounded_cloud(pts, Level.PILLAR_EAR.r, 8, 4)), place, 0.6)
			var bar := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, Level.gate_hang(p).pivot, 0))
			_fixed(_capsule(Level.RAIL_R, p.d + 2 * Level.RAIL_R), place * bar, 0.6, BAR)
		"fence":
			var rings := Level.rings_to_world(p, Level.fence_rings(p))
			for k in rings.size() - 1:
				var a := rings[k].c
				var d := rings[k + 1].c - a
				if d.length() > 1e-6:
					_fixed(_capsule(Level.RAIL_R, d.length() + 2 * Level.RAIL_R), Transform3D(_along(d.normalized()), a + d / 2))
		"rails":
			# One welded mesh per rail, a flat facet turned to where the ball touches it.
			var rail := Level.rails_lines(p, Level.rings_to_world(p, Level.rails_rings(p, level)))
			for line: Dictionary in rail.lines:
				_fixed(_mesh(Geo.rail_sweep(line.rings, line.off, Level.RAIL_R, RAILS_SIDES, Level.rails_contact(p.lines))), Transform3D.IDENTITY)
			for c: Vector3 in rail.caps:
				var cap := SphereShape3D.new()
				cap.radius = Level.RAIL_R
				_fixed(cap, Transform3D(Basis.IDENTITY, c))
		"pillar":
			var big: float = Level.PILLAR_R + Level.PILLAR_COLLAR.r
			var rise: float = Level.PILLAR_CAP - Level.PILLAR_COLLAR.h
			var pts := PackedVector3Array()
			for j in 7:
				var a := (j / 6.0) * (PI / 2)
				for k in 32:
					pts.push_back(Vector3(big * sin(a) * sin(k * TAU / 32), Level.PILLAR_H - rise + rise * cos(a), big * sin(a) * cos(k * TAU / 32)))
			_fixed(_hull(pts), place)
		"bumper", "magnet":
			var bands := Level.bumper_profile() if p.type == "bumper" else Level.magnet_profile()
			_fixed(_mesh(Geo.revolve(Level.join_bands(bands), 48)), Transform3D(Basis.IDENTITY, o))
			var at := (_rolled if _is_rolled else Transform3D.IDENTITY) * Transform3D(Basis.IDENTITY, o)
			if p.type == "bumper":
				_bumpers.append(at)
			else:
				_magnets.append(at)
		"goal":
			_fixed(_mesh(Geo.torus(Level.GOAL_R + Level.GOAL_RING.gap, Level.GOAL_RING.tube)), Transform3D(Basis.IDENTITY, o + Vector3(0, Level.GOAL_RING.y, 0)))
		"start":
			_fixed(_mesh(Geo.revolve(Level.start_pad_profile(), 48)), place)
		"tube":
			_add_tube(p)
		"hoop":
			var q := Level.hoop_ring(p)
			_fixed(_mesh(Geo.ring_mesh(q.c, q.d, Level.RING_R, Level.RING_T, Level.RING_SIDES, Level.RING_SEGMENTS)), Transform3D.IDENTITY)
		"jump":
			_add_jump(i, p)
		"kicker":
			if not Level.is_sliding(p):
				_fixed(_kicker_shape(p), Level.frame_of(p))


static func _kicker_shape(p: Dictionary) -> Shape3D:
	var h := Level.kicker_hull(p)
	return _hull(Geo.rounded_cloud(h.corners, h.r))


# A slab stood up as a wall, or banked: one hull, or with holes or a twist, and for a rolled curve, the floor it would
# have lying level, turned into place.
func _add_turned(p: Dictionary) -> void:
	if p.type == "curve":
		var roll := Level.CurveRoll.new(p)
		var flat := p.duplicate()
		flat.erase("roll")
		flat.merge({"x": 0.0, "y": 0.0, "z": 0.0, "rot": 0.0}, true)
		_add_floor(FloorMesh.new({"pieces": [flat]}), Transform3D(Level.yaw_basis(p.rot), Level.origin_of(p)), SOLID, roll.at)
		return
	var cuts := Level.hole_cuts(level, p)
	if cuts.is_empty() and not Level.is_twisted(p):
		var at := Level.frame_of(p)
		var wall := _body(PhysicsServer3D.BODY_MODE_STATIC, at, SOLID, 1.0)
		_shape(wall, _slab_hull(p))
		_walls[wall] = at.basis.y
		return
	var flat := p.duplicate()
	flat.merge({"x": 0.0, "y": 0.0, "z": 0.0, "rot": 0.0, "tilt": 0.0, "roll": 0.0}, true)
	var pieces: Array = [flat]
	for q in cuts:
		var c := (q[0] + q[2]) / 2
		pieces.append({"type": "hole", "x": c.x, "y": 0.0, "z": c.y, "w": q[0].distance_to(q[1]), "d": q[0].distance_to(q[3]), "rot": -rad_to_deg((q[1] - q[0]).angle())})
	_add_floor(FloorMesh.new({"pieces": pieces}), Level.frame_of(p), SOLID)


# A treadmill's rods, and the slope at each end of its opening that takes the ball on and off them: all still, but their
# surfaces run, so the ball feels them turn.
func _add_belt(p: Dictionary, place: Transform3D) -> void:
	var b := Level.belt_rods(p)
	for z: float in b.z:
		var rod := _body(PhysicsServer3D.BODY_MODE_STATIC, place * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, -Level.PLATFORM_THICKNESS / 2, z)), SOLID, 1.0)
		_shape(rod, _cylinder(b.r, 2 * b.half))
		_belts[rod] = -place.basis.z
		# Backward about local x, so the tops run toward local -z.
		_belt_turns[rod] = -place.basis.x / b.r
	var e := FloorMesh.BELT_EASE
	for side: float in [1.0, -1.0]:
		var pts := PackedVector3Array()
		for x: float in [1.0, -1.0]:
			for low: float in [0.0, 0.3]:
				pts.push_back(Vector3(x * b.ox, -FloorMesh.BELT_EASE_DROP - low, side * b.oz))
				pts.push_back(Vector3(x * (b.ox + e), -low, side * (b.oz + e)))
		var plate := _body(PhysicsServer3D.BODY_MODE_STATIC, place, SOLID, 1.0)
		_shape(plate, _hull(pts))
		_belts[plate] = -place.basis.z


# The inside is one smooth swept skin the ball rolls on; the wall behind it is solid blocks, so nothing slips in from
# outside. The blocks start a little outside the skin so their flat faces never narrow the bore.
func _add_tube(p: Dictionary) -> void:
	var rings := Level.rings_to_world(p, Level.tube_rings(p))
	if rings.size() < 2:
		return
	_fixed(_mesh(Geo.sweep_tube(rings, Level.TUBE_R, true, Level.TUBE_SKIN_SIDES)), Transform3D.IDENTITY, 0.6)
	var r_in := Level.TUBE_R / cos(PI / Level.TUBE_WALL_SIDES) + 0.005
	for pts in Geo.tube_wall_blocks(rings, r_in, Level.TUBE_R + Level.TUBE_SOLID_WALL, Level.TUBE_WALL_SIDES):
		_fixed(_hull(pts), Transform3D.IDENTITY, 0.6)
	for q: Geo.Ring in [rings[0], rings[-1]]:
		_fixed(_mesh(Geo.ring_mesh(q.c, q.d, Level.RING_R, Level.RING_T, Level.RING_SIDES, Level.RING_SEGMENTS)), Transform3D.IDENTITY)
	var t := Tube.new()
	for q in rings:
		t.centre.push_back(q.c)
	t.box = AABB(t.centre[0], Vector3.ZERO)
	for c in t.centre:
		t.box = t.box.expand(c)
	t.box = t.box.grow(Level.TUBE_R)
	var d := t.centre[-1] - t.centre[0]
	t.chord = Vector2(d.x, d.z).normalized()
	_tubes.append(t)


func _add_jump(i: int, p: Dictionary) -> void:
	var at := Level.frame_of(p)
	# The hull drawn, its top edge rounded: the pulled-in top ring pushed back out over the turn from up to the slope.
	var h := Level.jump_hull(p)
	var corners: PackedVector3Array = h.corners
	var half := corners.size() / 2
	var slope := atan2(Level.JUMP_H, Level.JUMP_RUN)
	var pts := PackedVector3Array()
	for k in half:
		var a := deg_to_rad(90.0 * (k / 13) + 90.0 * (k % 13) / 12)
		var out := Vector3(cos(a), 0, sin(a))
		for s in 3:
			pts.push_back(corners[half + k] + (out * sin(slope * s / 2) + Vector3.UP * cos(slope * s / 2)) * h.r)
		pts.push_back(corners[k] + (out * sin(slope) + Vector3.UP * cos(slope)) * h.r)
	_fixed(_hull(pts), at)
	var j := Jump.new()
	j.piece = p
	j.inverse = at.affine_inverse()
	j.up = at.basis.y
	j.half = Level.jump_pad_size(p) / 2
	j.route = _riding.route if _riding else null
	_jumps.append(j)


func _add_moving(i: int, p: Dictionary) -> void:
	var o := Level.origin_of(p)
	var yaw := Level.yaw_basis(Level.piece_rot(p))
	var place := Transform3D(yaw, o)
	_riding = null
	_is_rolled = false
	match p.type:
		"spinner":
			var at := Transform3D(Basis.IDENTITY, o + Vector3(0, Level.SPINNER_HEIGHT / 2, 0))
			var b := _body(PhysicsServer3D.BODY_MODE_KINEMATIC, at, SOLID, 0.5)
			_shape(b, _box(Vector3(p.length, Level.SPINNER_HEIGHT, Level.SPINNER_WIDTH)))
			spinners[i] = 0.0
			_spinner_bodies[i] = b
		"crate", "barrel", "cube":
			_add_prop(i, p)
		"bridge":
			_add_bridge(i, p, place)
		"plank":
			_add_plank(i, p, place)
		"seesaw":
			_add_seesaw(i, p, place)
		"board":
			_add_board(i, p)
		"gate":
			_add_gate(i, p, place)
		"stool":
			var s := Level.stool_slide(p)
			var along := Vector3(0, 0, 1) if Level.stool_along_z(p) else Vector3(1, 0, 0)
			var size := Vector3(p.w, p.h, p.d)
			var r := Level.prop_round(p.w, p.h, p.d)
			_add_slider(i, place * Transform3D(Basis.IDENTITY, along * s.at + Vector3(0, p.h / 2 + STOOL_LIFT, 0)), along, s, _box(size, r), PROP, 0.4, 0.05)
		"kicker":
			if Level.is_sliding(p):
				var s := Level.kicker_slide(p)
				_add_slider(i, place * Transform3D(Basis.IDENTITY, Vector3(s.at, 0, 0)), Vector3(1, 0, 0), s, _kicker_shape(p), SLIDER, 1.0, 0.0)
		"bean":
			var b := BeanPart.new()
			b.track = Level.BeanTrack.new(p)
			b.index = i
			b.rid = _body(PhysicsServer3D.BODY_MODE_KINEMATIC, b.track.at(0), SOLID, BEAN_FRICTION)
			b.state = PhysicsServer3D.body_get_direct_state(b.rid)
			_shape(b.rid, _capsule(Level.BEAN_R, p.len))
			_parts.append(b)
			_beans.append(b)
			planks.append(b)


func _add_prop(i: int, p: Dictionary) -> void:
	var turn := Level.turn_basis(p.rot, Level.piece_tilt(p), Level.piece_roll(p))
	var home := _shifted(i, Transform3D(turn, Level.origin_of(p) + Vector3(0, Level.prop_lift(p) + 0.02, 0)))
	var damp := dials.prop_damping
	var part := _dynamic(i, home, PROP, PROP_MASS, PROP_FRICTION, PROP_BOUNCE, damp, damp)
	if p.type == "barrel":
		var r := Level.prop_round(2 * p.r, p.h, 2 * p.r)
		_shape(part.rid, _cylinder(p.r, p.h, r))
		var side := PROP_MASS * (3 * pow(p.r - r, 2) + pow(p.h - 2 * r, 2)) / 12
		PhysicsServer3D.body_set_param(part.rid, PhysicsServer3D.BODY_PARAM_INERTIA, Vector3(side, PROP_MASS * pow(p.r - r, 2) / 2, side))
	else:
		var size := Vector3.ONE * Level.CUBE_S if p.type == "cube" else Vector3(p.w, p.h, p.d)
		var r := Level.prop_round(size.x, size.y, size.z) if p.type == "cube" else Level.crate_round(size.x, size.y, size.z)
		_shape(part.rid, _box(size, r))
		_box_inertia(part, PROP_MASS, size / 2 - Vector3.ONE * r)
	crates.append(part)
	_crate_homes.append(home)


# A chain of plank bodies on hinges, its two ends hinged to fixed anchors, placed in its rest pose so every joint
# starts satisfied.
func _add_bridge(i: int, p: Dictionary, place: Transform3D) -> void:
	var chain := Level.bridge_chain(p)
	var z90 := Basis(Vector3.BACK, PI / 2)
	var barrel := _cylinder(Level.BRIDGE_BARREL.r, p.w - 2 * Level.BRIDGE_BARREL.inset)
	var half: float = chain.seg / 2
	var ends: Array[RID] = []
	for e: Array in [[chain.hinges[0], 1.0], [chain.hinges[-1], -1.0]]:
		var at := place * Transform3D(Basis.IDENTITY, e[0])
		var a := _body(PhysicsServer3D.BODY_MODE_STATIC, at, SOLID, 1.0)
		var lug := Level.BRIDGE_LUG
		for x: float in [p.w / 2 - lug.x, -(p.w / 2 - lug.x)]:
			_shape(a, _box(Vector3(lug.w, lug.h, lug.d), lug.r), Transform3D(Basis.IDENTITY, Vector3(x, 0, e[1] * lug.z)))
		if e[1] < 0:
			_shape(a, barrel, Transform3D(z90))
		ends.append(a)
	var out: Array[Part] = []
	var prev := ends[0]
	var from := Transform3D.IDENTITY
	for q: Dictionary in chain.planks:
		var at := place * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(q.tilt)), q.at)
		var part := _dynamic(i, at, BRIDGE, PLANK_MASS, 1.0, 0.0, PLANK_DAMPING, PLANK_DAMPING)
		_shape(part.rid, _box(Vector3(p.w, Level.BRIDGE_PLANK_T, q.len), 0.04))
		# The hinge barrel across the plank's near end, drawn there and solid there.
		_shape(part.rid, barrel, Transform3D(z90, Vector3(0, 0, half)))
		_box_inertia(part, PLANK_MASS, Vector3(p.w, Level.BRIDGE_PLANK_T, q.len) / 2 - Vector3.ONE * 0.04)
		PhysicsServer3D.body_set_param(part.rid, PhysicsServer3D.BODY_PARAM_CENTER_OF_MASS, Vector3.ZERO)
		_hinge(prev, from, part.rid, Transform3D(Basis.IDENTITY, Vector3(0, 0, half)))
		prev = part.rid
		from = Transform3D(Basis.IDENTITY, Vector3(0, 0, -half))
		out.append(part)
	_hinge(prev, from, ends[1], Transform3D.IDENTITY)
	bridges[i] = out


# A free panel pinned through the middle of its base. With `freeze` it starts solid but unmoved, and falls free at the
# first touch of anything moving.
func _add_plank(i: int, p: Dictionary, place: Transform3D) -> void:
	var pose := Level.plank_pose(p)
	var hinge := Level.plank_hinge(p)
	var pivot := _anchor(i, place * Transform3D(Basis.IDENTITY, hinge), 0.6)
	var home := place * Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(pose.tilt)), pose.at)
	var part := _dynamic(i, _shifted(i, home), PROP, KNOCK_PLANK_MASS, 0.6, 0.05, 0.0, 0.02, p.get("freeze", false))
	var r := Level.PLANK_T / 2 - 0.01
	_shape(part.rid, _box(Vector3(p.w, p.h, Level.PLANK_T), r))
	_shape(part.rid, _cylinder(Level.PLANK_T / 2, p.w + 2 * Level.PLANK_BARREL), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, -p.h / 2, 0)))
	_box_inertia(part, KNOCK_PLANK_MASS, Vector3(p.w, p.h, Level.PLANK_T) / 2 - Vector3.ONE * r)
	PhysicsServer3D.body_set_param(part.rid, PhysicsServer3D.BODY_PARAM_CENTER_OF_MASS, Vector3.ZERO)
	for m in Level.plank_mounts(p):
		_shape(pivot, _box(m.size, Level.PLANK_MOUNT_R), Transform3D(Basis.IDENTITY, m.at - hinge))
	_hinge(pivot, Transform3D.IDENTITY, part.rid, Transform3D(Basis.IDENTITY, Vector3(0, -p.h / 2, 0)))
	planks.append(part)
	if part.frozen and riders.has(i):
		_carry(part.rid, home, riders[i], part)


# A board pinned at its middle on an axle between two solid posts, its weight on the axle, so it stays put until
# something rolls onto it.
func _add_seesaw(i: int, p: Dictionary, place: Transform3D) -> void:
	var axle := place * Transform3D(Basis.IDENTITY, Vector3(0, p.h, 0))
	var pivot := _anchor(i, axle, 0.5)
	var home := axle * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(Level.seesaw_tilt(p))))
	var part := _dynamic(i, _shifted(i, home), PROP, SEESAW_MASS, 1.0, 0.02, 0.0, 0.3, p.get("freeze", false))
	var t := Level.SEESAW_T
	var r := t / 2 - 0.01
	_shape(part.rid, _box(Vector3(p.w, t, p.d), r))
	_box_inertia(part, SEESAW_MASS, Vector3(p.w, t, p.d) / 2 - Vector3.ONE * r)
	var j := _hinge(pivot, Transform3D.IDENTITY, part.rid, Transform3D.IDENTITY)
	if p.has("dips"):
		var range := Level.seesaw_range(p)
		PhysicsServer3D.hinge_joint_set_flag(j, PhysicsServer3D.HINGE_JOINT_FLAG_USE_LIMIT, true)
		# Godot's hinge limits run clockwise.
		PhysicsServer3D.hinge_joint_set_param(j, PhysicsServer3D.HINGE_JOINT_LIMIT_LOWER, -deg_to_rad(range.y))
		PhysicsServer3D.hinge_joint_set_param(j, PhysicsServer3D.HINGE_JOINT_LIMIT_UPPER, -deg_to_rad(range.x))
	_riding = riders.get(i)
	var stub := Level.SEESAW_STUB
	var post := Vector3(Level.SEESAW_POST_W, Level.seesaw_post_h(p), Level.SEESAW_POST_D)
	for side: float in [1.0, -1.0]:
		_shape(pivot, _cylinder(stub.r, stub.l), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(side * (p.w / 2 + stub.l / 2 - stub.into), 0, 0)))
		_fixed(_box(post, Level.SEESAW_POST_R), place * Transform3D(Basis.IDENTITY, Vector3(side * (p.w / 2 + post.x / 2 + 0.05), post.y / 2, 0)), 0.5)
	_riding = null
	planks.append(part)
	if part.frozen and riders.has(i):
		_carry(part.rid, home, riders[i], part)


# A loose board that only slides straight up and down and turns about the level line square to its length.
func _add_board(i: int, p: Dictionary) -> void:
	var turn := Level.turn_basis(p.rot, p.tilt, p.get("roll", 0.0))
	var at := Transform3D(turn, Level.origin_of(p) + Vector3(0, Level.board_lift(p), 0))
	var along := turn.z if Vector2(turn.z.x, turn.z.z).length() > 1e-3 else turn.x
	along.y = 0
	var line := Vector3(along.z, 0, -along.x).normalized()
	# Both frames' x is the hinge line and y is up.
	var frame := Basis(line, Vector3.UP, line.cross(Vector3.UP))
	var part := _dynamic(i, at, PROP, BOARD_MASS, 0.8, 0.05, 0.0, 0.3, p.get("freeze", false))
	var r := Level.PLANK_T / 2 - 0.01
	_shape(part.rid, _box(Vector3(p.w, Level.PLANK_T, p.d), r))
	_box_inertia(part, BOARD_MASS, Vector3(p.w, Level.PLANK_T, p.d) / 2 - Vector3.ONE * r)
	_joint_6dof(_anchor(-1, at * Transform3D(turn.inverse())), Transform3D(frame), part.rid, Transform3D(turn.inverse() * frame), [1], [0])
	planks.append(part)


# A body on a track: it slides along local `along` between the track's ends and does nothing else.
func _add_slider(i: int, at: Transform3D, along: Vector3, slide: Dictionary, shape: Shape3D, layer: int, friction: float, bounce: float) -> void:
	var part := _dynamic(i, _shifted(i, at), layer, dials.slide_mass, friction, bounce)
	_shape(part.rid, shape)
	var world := at.basis * along
	# On a track along a world axis the other five ways are locked outright, which no push can bend.
	var axis := -1
	for k in [0, 2]:
		if absf(world[k]) > 0.99999:
			axis = k
	if axis >= 0 and not riders.has(i):
		for k in 3:
			PhysicsServer3D.body_set_axis_lock(part.rid, [PhysicsServer3D.BODY_AXIS_LINEAR_X, PhysicsServer3D.BODY_AXIS_LINEAR_Y, PhysicsServer3D.BODY_AXIS_LINEAR_Z][k], k != axis)
		for k in [PhysicsServer3D.BODY_AXIS_ANGULAR_X, PhysicsServer3D.BODY_AXIS_ANGULAR_Y, PhysicsServer3D.BODY_AXIS_ANGULAR_Z]:
			PhysicsServer3D.body_set_axis_lock(part.rid, k, true)
	var frame := Transform3D(Basis(Quaternion(Vector3.RIGHT, along)))
	var j := _joint()
	PhysicsServer3D.joint_make_slider(j, _anchor(i, at), frame, part.rid, frame)
	PhysicsServer3D.slider_joint_set_param(j, PhysicsServer3D.SLIDER_JOINT_LINEAR_LIMIT_LOWER, slide.lo - slide.at)
	PhysicsServer3D.slider_joint_set_param(j, PhysicsServer3D.SLIDER_JOINT_LINEAR_LIMIT_UPPER, slide.hi - slide.at)
	_sliders.append(part)
	planks.append(part)


# A chain of links hangs a cube from the bar, each joint bending any way but never twisting, so the links stay crossed.
# The top link also slides along the bar, stopped a link's width short of each beam.
func _add_gate(i: int, p: Dictionary, place: Transform3D) -> void:
	var hang := Level.gate_hang(p)
	var links := Level.gate_links(p)
	var pivot_at := place * Transform3D(Basis.IDENTITY, Vector3(0, hang.pivot, 0))
	var out: Array[Part] = []
	var half: float = Level.GATE_LINK.straight + Level.GATE_CHAIN_R
	for k in links.size():
		var part := _dynamic(i, pivot_at * Transform3D(Basis.IDENTITY, Vector3(0, links[k], 0)), LINK if k > 0 else TOP_LINK, GATE_LINK_MASS, 0.3, 0.0)
		_shape(part.rid, _capsule(Level.GATE_CHAIN_R, 2 * half))
		out.append(part)
	var c := Level.GATE_CUBE
	var r := Level.prop_round(c, c, c)
	var cube := _dynamic(i, place * Transform3D(Basis.IDENTITY, Vector3(0, hang.cube, 0)), CUBE, GATE_CUBE_MASS, PROP_FRICTION, PROP_BOUNCE)
	_shape(cube.rid, _box(Vector3.ONE * c, r))
	_box_inertia(cube, GATE_CUBE_MASS, Vector3.ONE * (c / 2 - r))
	out.append(cube)
	_gate_cubes.append(cube)
	var heights := PackedFloat64Array(links)
	heights.push_back(hang.cube - hang.pivot)
	# The joint between each and the one above: at the bar, halfway between two links, and at the cube's top.
	var reach: float = p.d / 2 - Level.SUPPORT_W / 2 - Level.GATE_CHAIN_R
	var above := _anchor(i, pivot_at)
	var above_y := 0.0
	for k in out.size():
		var y: float = 0.0 if k == 0 else -hang.chain if k == links.size() else (links[k - 1] + links[k]) / 2
		# Frames with x up the chain, so the turn held is the twist; z runs along the bar.
		var up := Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
		var j := _joint_6dof(above, Transform3D(up, Vector3(0, y - above_y, 0)), out[k].rid, Transform3D(up, Vector3(0, y - heights[k], 0)), [], [1, 2])
		if k == 0:
			PhysicsServer3D.generic_6dof_joint_set_flag(j, 2, PhysicsServer3D.G6DOF_JOINT_FLAG_ENABLE_LINEAR_LIMIT, true)
			PhysicsServer3D.generic_6dof_joint_set_param(j, 2, PhysicsServer3D.G6DOF_JOINT_LINEAR_LOWER_LIMIT, -reach)
			PhysicsServer3D.generic_6dof_joint_set_param(j, 2, PhysicsServer3D.G6DOF_JOINT_LINEAR_UPPER_LIMIT, reach)
		above = out[k].rid
		above_y = heights[k]
	bridges[i] = out


# --- Stepping ---

# Once every physics frame: takes up what the engine's last step did, then sets up the next. (fx, fz) is the level way
# the player faces; `throttle` pushes along it.
func tick(throttle: float, fx: float, fz: float) -> void:
	settle()
	for p in _parts:
		p.was = p.at
	_push_ball(throttle, fx, fz)
	_move_bodies()
	_v0 = ball.state.linear_velocity
	_pending = true


# Finishes the engine's last step: damping, bumpers, beans, jump pads. tick() does it; call it alone to read speeds.
func settle() -> void:
	if not _pending:
		return
	_pending = false
	time += STEP
	var s := ball.state
	# The web version's damping, applied where it applies it: after the step's own solve.
	s.linear_velocity /= 1 + STEP * dials.linear_damping
	s.angular_velocity /= 1 + STEP * dials.angular_damping
	_bounce_bumpers()
	_bounce_beans()
	for p in planks:
		if p.frozen and _touched(p):
			p.frozen = false
			PhysicsServer3D.body_set_mode(p.rid, PhysicsServer3D.BODY_MODE_RIGID)
	_launch()


# Whether something moving is against a waiting plank's panel, not only its hinge.
func _touched(p: Part) -> bool:
	for i in p.state.get_contact_count():
		if p.state.get_contact_local_shape(i) == 0:
			return true
	return false


func respawn() -> void:
	ball.state.transform = Transform3D(ball.state.transform.basis, spawn)
	ball.state.linear_velocity = Vector3.ZERO
	ball.state.angular_velocity = Vector3.ZERO
	ball.was = ball.at


# Direction along a tube at `b`, when it is inside one between its two mouths, with that tube.
func _tube_at(b: Vector3) -> Array:
	for t in _tubes:
		if not t.box.has_point(b):
			continue
		var best := Level.TUBE_R
		var dir := Vector3.ZERO
		var n := t.centre.size()
		for i in n - 1:
			var a := t.centre[i]
			var d := t.centre[i + 1] - a
			var l2 := d.length_squared()
			if l2 < 1e-9:
				continue
			var u := (b - a).dot(d) / l2
			if (i == 0 and u < 0) or (i == n - 2 and u > 1):
				continue
			var dist := b.distance_to(a + d * clampf(u, 0, 1))
			if dist < best:
				best = dist
				dir = d
		if dir != Vector3.ZERO:
			return [dir.normalized(), t]
	return []


func _push_ball(throttle: float, fx: float, fz: float) -> void:
	var t := dials
	_set_gravity()
	var s := ball.state
	var at := s.transform.origin
	var f := throttle * t.throttle_force
	# The push, the pull of the slope it is on, and the way the push heads along that slope.
	var push := Vector3(fx, 0, fz) * f
	var slope := Vector3.ZERO
	var heading := Vector3.ZERO
	# What is carrying the ball over the ground: a moving platform's speed, or a treadmill's.
	var carry := Vector3.ZERO
	var tube := _tube_at(at)
	if not tube.is_empty():
		# Inside a tube the push runs along it: by how well it lines up where the tube is level, by the way from mouth
		# to mouth where it is steep.
		var d: Vector3 = tube[0]
		var chord: Vector2 = tube[1].chord
		var along := fx * d.x + fz * d.z + (1 - Vector2(d.x, d.z).length()) * (fx * chord.x + fz * chord.y)
		push = d * (f * along)
		slope = d * (-t.gravity * d.y)
		heading = d * signf(f * along)
	else:
		_query.from = at
		_query.to = at - Vector3(0, Level.BALL_RADIUS * 1.6 + 0.1, 0)
		var hit := PhysicsServer3D.space_get_direct_state(space).intersect_ray(_query)
		if hit:
			var rode := _mover_of(hit.rid)
			if rode:
				carry = (rode.route.at(time + STEP) - rode.route.at(time)) / STEP
			var n: Vector3 = hit.normal
			if t.climb_assist > 0 and throttle != 0 and n.y > 0.2 and n.y < 0.999:
				# Gravity's pull along the slope, and the push laid along it.
				slope = Vector3(0, -t.gravity, 0).slide(n)
				heading = push.slide(n).normalized()
		if carry == Vector3.ZERO:
			carry = _belt_under() * t.belt_speed
	# Climb assist cancels a share of only the part of the slope's pull that works against the push.
	var back := slope.dot(heading)
	if back < 0:
		push -= heading * (back * t.climb_assist * minf(1, absf(throttle)))
	# The speed cap: the player's own push never takes the level speed past it, but still turns the ball there.
	var v := s.linear_velocity
	var r := Vector2(v.x - carry.x, v.z - carry.z)
	var cap := maxf(t.max_speed, r.length())
	var w := r + Vector2(push.x, push.z) * STEP
	if w.length() > cap:
		w = w * (cap / w.length()) - r
		push.x = w.x / STEP
		push.z = w.y / STEP
	# Drag acts on the ball's speed over the world, which would pull it back off what carries it: give that back.
	push += carry * t.linear_damping
	if t.wall_grip > 0:
		push.y += _wall_grip()
	push += _magnet_pull(at)
	PhysicsServer3D.body_apply_central_force(ball.rid, push)


func _mover_of(rid: RID) -> MoverPart:
	for m in movers:
		for b: RID in m.bodies.values():
			if b == rid:
				return m
	return null


# The way the treadmill under the ball carries, if it is touching one.
func _belt_under() -> Vector3:
	if not _belts.is_empty():
		for i in ball.state.get_contact_count():
			var d: Variant = _belts.get(ball.state.get_contact_collider(i))
			if d != null:
				return d
	return Vector3.ZERO


# Off the ground, an upright slab's big face the ball is pressed against carries up to wall_grip of its weight, no more
# than the press allows.
func _wall_grip() -> float:
	var press := 0.0
	var s := ball.state
	for i in s.get_contact_count():
		var n := s.get_contact_local_normal(i)
		if n.y > 0.3:
			return 0.0
		var face: Variant = _walls.get(s.get_contact_collider(i))
		if face != null and absf(n.y) < 0.3 and absf(n.dot(face)) > 0.9:
			press += maxf(0, s.get_contact_impulse(i).dot(n)) / STEP
	return minf(dials.wall_grip * dials.gravity, press)


# A pull toward each magnet's axis in its own frame, full against it and fading to nothing at its reach. The level part is
# held under the throttle, so the ball can always be driven off.
func _magnet_pull(at: Vector3) -> Vector3:
	var t := dials
	var out := Vector3.ZERO
	for m in _magnets:
		var l := at * m
		var d := Vector2(l.x, l.z).length()
		if d < 1e-6 or d >= Level.MAGNET_REACH or l.y < -Level.BALL_RADIUS or l.y > Level.MAGNET_H + 2 * Level.BALL_RADIUS:
			continue
		var near := minf(1, (Level.MAGNET_REACH - d) / (Level.MAGNET_REACH - Level.MAGNET_R - Level.BALL_RADIUS))
		var pull := m.basis * Vector3(-l.x, 0, -l.z) * (t.magnet_force * pow(near, t.magnet_falloff) / d)
		var across := Vector2(pull.x, pull.z).length()
		var cap := minf(t.magnet_hold, 0.9) * t.throttle_force
		var k := cap / across if across > cap else 1.0
		out += Vector3(pull.x * k, pull.y, pull.z * k)
	return out


func _move_bodies() -> void:
	var t := dials
	for i in crates.size():
		if crates[i].at.origin.y < respawn_y:
			crates[i].state.transform = _crate_homes[i]
			crates[i].state.linear_velocity = Vector3.ZERO
			crates[i].state.angular_velocity = Vector3.ZERO
	var next := time + STEP
	for m in movers:
		var at := Transform3D(Basis.IDENTITY, m.route.at(next))
		for b: RID in m.bodies.values():
			PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, at)
	for b in _beans:
		var at := b.track.at(next)
		b.velocity = (at.origin - b.track.at(time).origin) / STEP
		PhysicsServer3D.body_set_state(b.rid, PhysicsServer3D.BODY_STATE_TRANSFORM, at)
	for c in _carried:
		if c.part == null or c.part.frozen:
			PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(c.home.basis, c.home.origin + c.route.shift(next)))
	for i: int in spinners:
		spinners[i] += level.pieces[i].speed * STEP
		var home := Level.origin_of(level.pieces[i]) + Vector3(0, Level.SPINNER_HEIGHT / 2, 0)
		PhysicsServer3D.body_set_state(_spinner_bodies[i], PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(Vector3.UP, spinners[i]), home))
	for c in _gate_cubes:
		PhysicsServer3D.body_apply_central_force(c.rid, c.state.linear_velocity * (-GATE_CUBE_DRAG * GATE_CUBE_MASS))
	# A slider the ball is pushing moves freely; let go it is slowed, by no more than stops it in this step.
	if not _sliders.is_empty():
		for i in ball.state.get_contact_count():
			_last_pushed[ball.state.get_contact_collider(i)] = time
		for p in _sliders:
			var v := p.state.linear_velocity
			var speed := v.length()
			if speed > 1e-6 and time - _last_pushed.get(p.rid, -INF) >= SLIDE_GRACE:
				PhysicsServer3D.body_apply_central_force(p.rid, v * (-t.slide_mass * minf(t.slide_drag + t.slide_friction / speed, 1 / STEP)))
	if _belt_speed != t.belt_speed:
		_belt_speed = t.belt_speed
		for part: RID in _belts:
			if _belt_turns.has(part):
				PhysicsServer3D.body_set_state(part, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, _belt_turns[part] * _belt_speed)
			else:
				PhysicsServer3D.body_set_state(part, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, _belts[part] * _belt_speed)
	belt_travel += _belt_speed * STEP


# Throws the ball off along `n` at `share` of the speed it came in with, never slower than `least`, measured against
# whatever hit it moving at `base`; its speed across `n` is kept.
func _throw(n: Vector3, base: Vector3, share: float, least: float) -> void:
	var came := (_v0 - base).dot(n)
	if came >= 0:
		return
	var v := ball.state.linear_velocity
	var left := (v - base).dot(n)
	var want := maxf(least, -came * share)
	if left < want:
		ball.state.linear_velocity = v + n * (want - left)


func _bounce_bumpers() -> void:
	for m in _bumpers:
		var l := ball.state.transform.origin * m
		var d := Vector2(l.x, l.z).length()
		if d > 1e-6 and d <= Level.BUMPER_R + Level.BALL_RADIUS + 0.05 and l.y >= 0 and l.y <= Level.BUMPER_H:
			_throw(m.basis * Vector3(l.x / d, 0, l.z / d), Vector3.ZERO, dials.bumper_bounce, dials.bumper_kick)


# Like a bumper's side, out from the nearest point of the bean's axis, against the bean's own motion.
func _bounce_beans() -> void:
	for b in _beans:
		var m := b.track.at(time)
		var h := maxf(0, b.track.piece.len / 2 - Level.BEAN_R)
		var out := ball.state.transform.origin - (m.origin + m.basis.y * clampf((ball.state.transform.origin - m.origin).dot(m.basis.y), -h, h))
		var d := out.length()
		if d > 1e-6 and d <= Level.BEAN_R + Level.BALL_RADIUS + 0.05:
			_throw(out / d, b.velocity, dials.bumper_bounce, BEAN_KICK)


# In a pad's launch zone the ball's speed out of the pad becomes what carries it the pad's rise above its top from where it
# is, so setting it again on the way up adds nothing; its speed across the pad is left as it is.
func _launch() -> void:
	for j in _jumps:
		var shift := j.route.shift(time) if j.route else Vector3.ZERO
		var l := j.inverse * (ball.state.transform.origin - shift)
		var up := l.y - Level.JUMP_H - Level.BALL_RADIUS
		if absf(l.x) > j.half or absf(l.z) > j.half or up > Level.JUMP_REACH or up < -0.3:
			continue
		var base := (shift - j.route.shift(time - STEP)) / STEP if j.route else Vector3.ZERO
		var v := ball.state.linear_velocity
		var speed := (v - base).dot(j.up)
		var want := launch_speed(j.piece.rise - maxf(0, up))
		if speed < want:
			ball.state.linear_velocity = v + j.up * (want - speed)


# The upward speed that carries the ball `rise` up before it stops climbing, stepped the way the physics steps it.
func launch_speed(rise: float) -> float:
	var g := dials.gravity * STEP
	var c := 1 + dials.linear_damping * STEP
	var lo := 0.0
	var hi := 2 * sqrt(2 * dials.gravity * rise) + 10
	for i in 24:
		var m := (lo + hi) / 2
		var v := m
		var y := 0.0
		while v > 0:
			v = (v - g) / c
			y += v * STEP
		if y < rise:
			lo = m
		else:
			hi = m
	return hi
