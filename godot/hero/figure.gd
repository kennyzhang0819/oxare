@tool
class_name Figure
extends Node3D
# Who the player is, as drawn: a small one with black hair over one eye, a dark coat, a scarf and a halo. Made of simple
# shapes and moved by hand every frame from how fast it goes, whether it stands on something and what it holds. It looks
# along -z; its origin is between its feet.

const COAT := preload("res://hero/coat.tres")
const HAIR := preload("res://hero/hair.tres")
const SKIN := preload("res://hero/skin.tres")
const BOOT := preload("res://hero/boot.tres")
const TROUSER := preload("res://hero/trouser.tres")
const STREAK := preload("res://hero/streak.tres")
const SCARF := preload("res://hero/scarf.tres")
const EYE := preload("res://hero/eye.tres")

# Heights off the ground, and lengths of limbs.
const _HIP := 0.53
const _THIGH := 0.232
const _SHIN := 0.232
const _SHOULDER := 0.95
const _UPPER := 0.2
const _FORE := 0.2
const _HEAD := 1.24
const _SKULL := 0.235
const _HALO := 1.62
# The scarf hangs from behind the neck in so many pieces, each so long.
const _KNOT := Vector3(0.07, 1.02, 0.11)
const _TAIL := 9
const _PIECE := 0.1
# The wind over the plane, that nothing stops.
const _BREEZE := Vector3(2.6, 0, -1.1)
# How far it goes on two steps, slowly and at a run.
const _STRIDE := Vector2(0.9, 2.3)
const _RUN := 6.5

# How it moves, set by whoever moves it: its speed in its own space, and what it is doing.
var speed := Vector3.ZERO
var grounded := true
var holding := false

var _phase := 0.0
var _time := 0.0
var _lean := Vector2.ZERO
var _squash := 0.0
var _squash_speed := 0.0
var _air := 0.0
var _hold := 0.0
var _hang := Vector3.ZERO
# The scarf's points and where they were, in its own space, and which way that lay then.
var _tail := PackedVector3Array()
var _tail_was := PackedVector3Array()
var _lay_was := Basis.IDENTITY
# A bone to each point: a mesh made afresh every frame would cost the renderer far more than one that is only posed.
var _spine: Skeleton3D

var _body := Node3D.new()
var _head := Node3D.new()
var _coat: MeshInstance3D
var _halo: MeshInstance3D
var _limbs: Array[MeshInstance3D] = []
var _boots: Array[MeshInstance3D] = []
var _hands: Array[MeshInstance3D] = []


func _ready() -> void:
	Made.clear(self)
	_body = Node3D.new()
	_head = Node3D.new()
	Made.child(self, _body)
	_body.add_child(_head)
	_coat = Made.mesh(_body, Model.shared("figure coat", _draw_coat))
	Made.mesh(_head, Model.shared("figure head", _draw_head))
	Made.mesh(_body, Model.shared("figure scarf", func(m: Model) -> void:
		m.add(Surf.smooth(Geo.torus(0.112, 0.052, 12, 28)), SCARF, Transform3D(Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(1.05, 0.95, 1)), Vector3(0, 1.015, 0.005)))))
	_make_ribbon()
	_tail.clear()
	for k in _TAIL + 1:
		_tail.push_back(_KNOT + Vector3(0, -k * _PIECE, 0.02 * k))
	_tail_was = _tail.duplicate()
	_lay_was = global_basis if is_inside_tree() else Basis.IDENTITY
	_halo = Made.mesh(self, Model.shared("figure halo", func(m: Model) -> void: m.add(Machined.hoop(0.175, 0.016, 40), Paint.LIGHT)), Transform3D.IDENTITY, false)
	_limbs.clear()
	_boots.clear()
	_hands.clear()
	for i in 2:
		_boots.append(Made.mesh(self, Model.shared("figure boot", _draw_boot)))
		for part: Array in [["thigh", _THIGH, 0.075, 0.06, TROUSER], ["shin", _SHIN, 0.06, 0.05, TROUSER]]:
			_limbs.append(Made.mesh(self, Model.shared("figure " + part[0], _draw_limb.bind(part[1], part[2], part[3], part[4]))))
	for i in 2:
		_hands.append(Made.mesh(self, Model.shared("figure hand", func(m: Model) -> void: m.add(Surf.ball(0.05, 16, 10), SKIN))))
		for part: Array in [["upper", _UPPER, 0.058, 0.058, COAT], ["fore", _FORE, 0.058, 0.078, COAT]]:
			_limbs.append(Made.mesh(self, Model.shared("figure " + part[0], _draw_limb.bind(part[1], part[2], part[3], part[4]))))
	move(0)


# It has come down on something, at this speed.
func land(fast: float) -> void:
	_squash_speed -= clampf(fast * 0.16, 0, 1.6)


# Stands just as another does at this moment.
func pose_like(other: Figure) -> void:
	for key: StringName in [&"speed", &"grounded", &"holding", &"_phase", &"_time", &"_lean", &"_squash", &"_air", &"_hold", &"_hang", &"_lay_was"]:
		set(key, other.get(key))
	_tail = other._tail.duplicate()
	_tail_was = other._tail_was.duplicate()
	move(0)


func move(delta: float) -> void:
	_time += delta
	var flat := Vector2(speed.x, speed.z)
	var fast := clampf(flat.length() / _RUN, 0, 1.2)
	_phase = fposmod(_phase + flat.length() * delta / lerpf(_STRIDE.x, _STRIDE.y, minf(fast, 1)), 1)
	_air = move_toward(_air, 0.0 if grounded else 1.0, delta * 9)
	_hold = move_toward(_hold, 1.0 if holding else 0.0, delta * 7)
	_lean = _lean.lerp(flat / _RUN, 1 - exp(-10 * delta))
	# A spring that takes up a landing.
	_squash_speed += (-_squash * 260 - _squash_speed * 22) * delta
	_squash += _squash_speed * delta
	_hang = _hang.lerp(Vector3(-speed.x * 0.028, clampf(-speed.y * 0.03, -0.12, 0.28), -speed.z * 0.036), 1 - exp(-9 * delta))
	var going := smoothstep(0.02, 0.25, fast) * (1 - _air)
	var bob := (0.035 * fast * going) * -cos(_phase * TAU * 2) + 0.008 * sin(_time * 2.1) * (1 - going)
	var up := bob + _squash
	var turn := Basis(Vector3.UP, 0.1 * sin(_phase * TAU) * going)
	var tip := Basis(Vector3.RIGHT, _lean.y * 0.24) * Basis(Vector3.BACK, -_lean.x * 0.18)
	_body.transform = Transform3D(tip * turn, Vector3(0, up, 0))
	_coat.scale = Vector3(1 - _squash * 0.6, 1 + _squash * 0.7, 1 - _squash * 0.6)
	_coat.set_instance_shader_parameter(&"sway", tip.inverse() * (_hang + _breeze() * 0.012))
	_head.transform = Transform3D(Basis(Vector3.RIGHT, -_lean.y * 0.16 + clampf(speed.y * 0.03, -0.25, 0.2) * _air + 0.03 * sin(_time * 1.3) * (1 - going)), Vector3(0, _HEAD + _squash * 0.4, 0))
	_halo.transform = Transform3D(Basis(Vector3.RIGHT, 0.2 + _hang.z * 1.4) * Basis(Vector3.BACK, -_hang.x * 1.4), (_body.transform * Vector3(0, _HALO, 0.02)) + _hang * 0.5 + Vector3(0, 0.022 * sin(_time * 2.4) - _squash * 0.3, 0))
	for i in 2:
		_step(i, fast, going, tip, up)
		_swing(i, fast, going)
	if delta > 0:
		_trail(minf(delta, 1.0 / 30))
	_pose_ribbon()


# The scarf drags behind in the wind of its going, and keeps its place in the world as the figure turns under it.
func _trail(delta: float) -> void:
	var turned := (global_basis.inverse() * _lay_was).orthonormalized()
	var breeze := _breeze()
	_lay_was = global_basis
	_tail[0] = _body.transform * _KNOT
	for k in range(1, _TAIL + 1):
		var at := turned * _tail[k]
		var was := turned * _tail_was[k]
		var flutter := Vector3(sin(_time * 9 - k * 0.9), 0.5 * sin(_time * 7 - k * 0.7), 0) * (0.6 + 0.5 * speed.length())
		var pull := Vector3(0, -7, 0) - speed * 3.4 + breeze + flutter
		_tail_was[k] = at
		_tail[k] = at + (at - was) * 0.9 + pull * delta * delta
	for turn in 4:
		for k in range(1, _TAIL + 1):
			var off := _tail[k] - _tail[k - 1]
			off = off.normalized() * _PIECE if off.length() > 1e-4 else Vector3.DOWN * _PIECE
			if k == 1:
				_tail[k] = _tail[0] + off
			else:
				var half := (_tail[k - 1] + off - _tail[k]) / 2
				_tail[k] += half
				_tail[k - 1] -= half * 0.8
			# Clear of the back and off the ground.
			var clear := 0.15 + 0.13 * clampf((0.95 - _tail[k].y) / 0.6, 0, 1)
			if absf(_tail[k].x) < 0.25 and _tail[k].z < clear and _tail[k].y < 1.0:
				_tail[k].z = lerpf(_tail[k].z, clear, 0.6)
			_tail[k].y = maxf(_tail[k].y, 0.03)


# The wind as it blows on it, in gusts.
func _breeze() -> Vector3:
	return global_basis.inverse() * _BREEZE * (0.8 + 0.45 * sin(_time * 1.1) + 0.25 * sin(_time * 2.7))


func _make_ribbon() -> void:
	_spine = Skeleton3D.new()
	Made.child(self, _spine)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var pos := PackedVector3Array()
	var normal := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var idx := PackedInt32Array()
	for face: float in [1.0, -1.0]:
		var first := pos.size()
		for k in _TAIL + 1:
			var wide := lerpf(0.045, 0.075, float(k) / _TAIL)
			for x: float in [-wide, wide]:
				pos.push_back(Vector3(x, 0, 0.004 * face))
				normal.push_back(Vector3(0, 0, face))
				bones.append_array([k, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
		for k in _TAIL:
			var a := first + 2 * k
			idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2] if face > 0 else [a, a + 3, a + 1, a, a + 2, a + 3])
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, SCARF)
	for k in _TAIL + 1:
		_spine.add_bone("tail %d" % k)
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = mesh
	ribbon.custom_aabb = AABB(Vector3(-1.4, -0.5, -1.4), Vector3(2.8, 3, 2.8))
	_spine.add_child(ribbon)
	ribbon.skin = _spine.create_skin_from_rest_transforms()
	ribbon.skeleton = NodePath("..")


# Each bone looks down the scarf (+y up it), its flat side out.
func _pose_ribbon() -> void:
	for k in _TAIL + 1:
		var up := (_tail[maxi(k - 1, 0)] - _tail[mini(k + 1, _TAIL)]).normalized()
		var side := up.cross(Vector3.BACK if absf(up.z) < 0.7 else Vector3.UP).normalized()
		if side.x < 0:
			side = -side
		_spine.set_bone_pose(k, Transform3D(Basis(side, up, side.cross(up)), _tail[k]))


# One leg: its foot goes round, back along the ground and forward through the air; its knee is where that leaves it.
func _step(i: int, fast: float, going: float, tip: Basis, up: float) -> void:
	var side := 0.095 * (i * 2 - 1)
	var way := Vector3(speed.x, 0, speed.z).normalized() if speed.length() > 0.05 else Vector3.FORWARD
	var at := fposmod(_phase + 0.5 * i, 1)
	var stands := lerpf(0.62, 0.42, minf(fast, 1))
	var reach := lerpf(_STRIDE.x, _STRIDE.y, minf(fast, 1)) * stands * 0.42
	var along := 0.0
	var lift := 0.0
	if at < stands:
		along = lerpf(reach, -reach, at / stands)
	else:
		var t := (at - stands) / (1 - stands)
		along = lerpf(-reach, reach, smoothstep(0, 1, t))
		lift = sin(PI * t) * lerpf(0.08, 0.27, minf(fast, 1)) * (1 + 0.5 * (1 - t))
	var foot := Vector3(side, 0.045 + lift * going, 0) + way * along * going
	# In the air one knee comes up and both feet trail.
	var rising := clampf(speed.y * 0.12, -1, 1)
	var aloft := Vector3(side, 0.2 + (0.2 if i == 0 else 0.02) * maxf(rising, 0.15), (-0.2 if i == 0 else 0.2) * (0.4 + 0.6 * maxf(rising, 0)))
	foot = foot.lerp(aloft, _air)
	var hip := Vector3(0, up, 0) + tip * Vector3(side * 0.9, _HIP, 0)
	var knee := _bend(hip, foot + Vector3(0, 0.03, 0), _THIGH, _SHIN, Vector3.FORWARD)
	_lay(_limbs[i * 2], hip, knee)
	_lay(_limbs[i * 2 + 1], knee, foot + Vector3(0, 0.03, 0))
	var pitch := (-0.7 * lift / 0.27 * going if at >= stands else 0.0) - 0.5 * _air
	_boots[i].transform = Transform3D(Basis.looking_at(way.lerp(Vector3.FORWARD, 1 - going) + Vector3(0, 0, -0.01)) * Basis(Vector3.RIGHT, pitch), foot)


# One arm: against the leg on its side at a run, out in the air, up when it holds something.
func _swing(i: int, fast: float, going: float) -> void:
	var out := i * 2 - 1.0
	var root := _body.transform * Vector3(0.168 * out, _SHOULDER + _squash * 0.3, 0)
	var back := sin((_phase + 0.5 * i) * TAU + 0.6) * lerpf(0.25, 0.95, minf(fast, 1)) * going
	var down := Basis(Vector3.BACK, 0.16 * out + 0.75 * out * _air) * Basis(Vector3.RIGHT, -back + 0.35 * _air)
	var upper := down * Vector3.DOWN
	var fore := down * Basis(Vector3.RIGHT, 0.25 + 1.15 * fast * going + 0.4 * _air) * Vector3.DOWN
	upper = upper.slerp(Vector3(0.35 * out, 0.9, -0.2).normalized(), _hold)
	fore = fore.slerp(Vector3(-0.1 * out, 1, -0.05).normalized(), _hold)
	var elbow := root + _body.basis * upper * _UPPER
	var hand := elbow + _body.basis * fore * _FORE
	_lay(_limbs[4 + i * 2], root, elbow)
	_lay(_limbs[5 + i * 2], elbow, hand)
	_hands[i].position = hand + (hand - elbow).normalized() * 0.025


# Where the joint between two bones is, bent toward `way`.
static func _bend(a: Vector3, b: Vector3, one: float, two: float, way: Vector3) -> Vector3:
	var d := minf(a.distance_to(b), (one + two) * 0.999)
	var u := (b - a).normalized()
	var along := (one * one - two * two + d * d) / (2 * d)
	var side := (way - u * way.dot(u)).normalized()
	return a + u * along + side * sqrt(maxf(one * one - along * along, 0))


# A limb hangs down from its origin.
static func _lay(limb: Node3D, from: Vector3, to: Vector3) -> void:
	var down := (from - to).normalized()
	var side := down.cross(Vector3.FORWARD if absf(down.z) < 0.9 else Vector3.UP).normalized()
	limb.transform = Transform3D(Basis(side, down, side.cross(down)), from)


# --- Its shapes ---

static func _draw_limb(m: Model, long: float, thick: float, thin: float, paint: Material) -> void:
	m.add(tapered(PackedVector3Array([Vector3(0, thick * 0.7, 0), Vector3(0, thick * 0.35, 0), Vector3(0, -long * 0.5, 0), Vector3(0, -long, 0), Vector3(0, -long - thin * 0.6, 0)]), PackedFloat64Array([thick * 0.5, thick, (thick + thin) / 2, thin, thin * 0.5]), 12), paint)


static func _draw_boot(m: Model) -> void:
	m.add(Surf.rounded_box(Vector3(0.125, 0.09, 0.23), 0.042, 3), BOOT, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.035)))
	m.add(tapered(PackedVector3Array([Vector3(0, -0.02, 0.005), Vector3(0, 0.09, 0), Vector3(0, 0.14, 0), Vector3(0, 0.141, 0)]), PackedFloat64Array([0.056, 0.066, 0.071, 0.045]), 16), BOOT)


# An A-line down from a high collar, longer behind, with a line of light round its hem.
static func _draw_coat(m: Model) -> void:
	var rows := [[1.03, 0.1, 0.095], [1.0, 0.155, 0.12], [0.95, 0.185, 0.135], [0.84, 0.175, 0.135], [0.72, 0.17, 0.14], [0.6, 0.2, 0.175], [0.48, 0.245, 0.225], [0.36, 0.285, 0.265]]
	var n := 32
	var out := Surf.new()
	for r in rows.size():
		var row: Array = rows[r]
		var hang := clampf((0.74 - row[0]) / 0.38, 0, 1)
		for k in n + 1:
			var a := TAU * k / n
			# Behind (+z) it comes down further, and it is open a little in front.
			var y: float = row[0] - 0.13 * hang * hang * (0.5 + 0.5 * cos(a))
			var fold := 1 + 0.045 * hang * sin(a * 7)
			var p := Vector3(sin(a) * row[1] * fold, y, cos(a) * row[2] * fold)
			out.vert(p, Vector3(sin(a) / row[1], 0.25, cos(a) / row[2]).normalized(), Vector2(float(k) / n, hang))
	for r in rows.size() - 1:
		for k in n:
			var i := r * (n + 1) + k
			out.quad(i, i + 1, i + n + 2, i + n + 1)
	m.add(out, COAT)
	m.add(out.turned(), COAT)


static func _draw_head(m: Model) -> void:
	m.add(Surf.ball(_SKULL, 32, 20), SKIN, Transform3D(Basis.from_scale(Vector3(0.96, 1, 0.94)), Vector3.ZERO))
	m.add(tapered(PackedVector3Array([Vector3(0, -0.28, 0.01), Vector3(0, -0.18, 0)]), PackedFloat64Array([0.07, 0.07]), 12), SKIN)
	# The eye that shows, and the other under the fringe.
	for x: float in [-0.078, 0.078]:
		var at := Vector3(x, -0.045, 0).normalized()
		var on := Vector3(x, -0.045, -sqrt(_SKULL * _SKULL - x * x - 0.002) * 0.945)
		m.add(Surf.ball(0.034, 14, 10), EYE, Transform3D(Basis.looking_at(on.normalized()) * Basis.from_scale(Vector3(0.78, 1.5, 0.35)), on))
		m.add(Surf.ball(0.009, 8, 6), SKIN, Transform3D(Basis.IDENTITY, on + Vector3(0.012, 0.022, -0.012)))
	# Hair: a cap over the back and the crown, and locks from the crown out over it.
	var r := _SKULL * 1.045
	m.add(_cap(r), HAIR)
	var crown := Vector3(0.05, 1, 0.12).normalized()
	for k in 15:
		var a := lerpf(-0.36, 0.36, k / 14.0) * TAU
		var low := lerpf(-0.62, -0.42, absf(k - 7) / 7.0) - 0.06 * (k % 2)
		m.add(_lock(crown, Vector3(sin(a), low, cos(a)), r, 0.062, 0.05 + 0.025 * (k % 3)), STREAK if k == 11 else HAIR)
	for q: Array in [[-0.95, -0.2, 0.085], [-0.66, -0.5, 0.1], [-0.36, -0.52, 0.105], [-0.06, -0.24, 0.095], [0.28, 0.02, 0.08], [0.66, 0.02, 0.075]]:
		m.add(_lock(crown, Vector3(q[0], q[1], -0.95), r * 1.02, q[2], 0.012), HAIR)


# The back and top of a ball, down to a hairline.
static func _cap(r: float) -> Surf:
	var out := Surf.new()
	var around := 28
	var rows := 12
	for j in rows + 1:
		for k in around + 1:
			var a := TAU * k / around
			var front := 0.5 - 0.5 * cos(a)
			var to := lerpf(2.25, 0.95, smoothstep(0.45, 0.85, front))
			var t := to * j / rows
			var n := Vector3(sin(t) * sin(a), cos(t), sin(t) * cos(a))
			out.vert(n * r * Vector3(0.97, 1, 0.96), n)
	for j in rows:
		for k in around:
			var i := j * (around + 1) + k
			out.quad(i, i + 1, i + around + 2, i + around + 1)
	return out


# A lock from the crown over the head to where `to` points, flicked out from it at its end.
static func _lock(crown: Vector3, to: Vector3, r: float, wide: float, flick: float) -> Surf:
	var end := to.normalized()
	var pts := PackedVector3Array()
	var thick := PackedFloat64Array()
	for k in 9:
		var t := k / 8.0
		pts.push_back(crown.slerp(end, t) * (r + 0.012 + flick * pow(t, 3)))
		thick.push_back(wide * sin(PI * pow(clampf(0.12 + 0.88 * t, 0, 1), 0.85)) + 0.004)
	return tapered(pts, thick, 8, 0.34)


# A round bar along a line of points, as thick at each as told; `flat` squashes it toward the origin.
static func tapered(pts: PackedVector3Array, thick: PackedFloat64Array, sides := 10, flat := 1.0) -> Surf:
	var out := Surf.new()
	var last := pts.size() - 1
	for i in last + 1:
		var along := (pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]).normalized()
		var over := pts[i].normalized() if flat < 1 else (Vector3.BACK if absf(along.z) < 0.9 else Vector3.RIGHT)
		var side := along.cross(over).normalized()
		over = side.cross(along)
		for k in sides + 1:
			var a := TAU * k / sides
			out.vert(pts[i] + (side * cos(a) + over * sin(a) * flat) * thick[i], (side * cos(a) * flat + over * sin(a)).normalized(), Vector2(float(k) / sides, 0))
	for i in last:
		for k in sides:
			var j := i * (sides + 1) + k
			out.quad(j, j + 1, j + sides + 2, j + sides + 1)
	return out
