@tool
class_name JumpPad
extends AnimatableBody3D
# A ramp's ribs all round, light running up them to a plate on a spring in the middle that punches up: it throws whatever
# ball comes over that straight up.

const HEIGHT := 0.35
# How high over its top the launch zone reaches.
const REACH := 0.5
const _RUN := 1.0
const _PLATE := 0.17
const _PUNCH := 0.55

## Width (x) and length (z), ramps and all.
@export var size := Vector2(4, 4):
	set(v):
		size = v.max(Vector2(3, 3))
		Made.again(self)
## How high it throws the ball above its top.
@export_range(0.5, 30, 0.5, "or_greater") var rise := 6.0

var _was: Vector3
var _plate: MeshInstance3D

@onready var _zone: Area3D = $Zone
@onready var _burst: GPUParticles3D = $Burst


func _ready() -> void:
	_build()
	_was = global_position
	set_physics_process(not Engine.is_editor_hint())


# Over the plate the ball's speed off the pad becomes what carries it the pad's rise above its top from where it is, so
# setting it again on the way up adds nothing. Its speed across the pad is left as it is.
func _physics_process(delta: float) -> void:
	var moving := (global_position - _was) / delta
	_was = global_position
	for ball: Ball in _zone.get_overlapping_bodies():
		var at := global_transform.affine_inverse() * ball.global_position
		var up := at.y - HEIGHT - Ball.RADIUS
		if Vector2(at.x, at.z).length() <= _radius() and up <= REACH and up >= -0.3:
			if ball.launch(global_basis.y, moving, rise - maxf(0, up)):
				_burst.restart()
				_punch()


func _punch() -> void:
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(_plate, ^"position:y", _PUNCH, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_plate, ^"position:y", 0.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# Of the plate, and of what sets it off.
func _radius() -> float:
	return _PLATE * minf(size.x, size.y)


# The flat top's outline moved out by `u`, at height `y`.
func _ring(u: float, y: float) -> PackedVector3Array:
	var h := size / 2 - Vector2(_RUN - u, _RUN - u)
	var r := minf(size.x, size.y) / 2 - _RUN + u
	var out := PackedVector3Array()
	for v in Poly.round_rect(2 * h.x, 2 * h.y, r, Vector2.ZERO, 16):
		out.push_back(Vector3(v.x, y, v.y))
	return out


func _build() -> void:
	Made.clear(self)
	Made.clear(_zone)
	Made.mesh(self, Model.shared("jump %s" % size, _draw))
	Made.mesh(self, Model.shared("jump light %s" % _radius(), _draw_rising), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT, 0)), false)
	_plate = Made.mesh(self, Model.shared("jump plate %s" % _radius(), _draw_plate))
	# The solid's points: its foot, and its top edge rounded from flat to the slope.
	var pts := PackedVector3Array()
	var r := _round()
	var slope := atan2(HEIGHT, _RUN)
	for k in 4:
		var a := slope * k / 3
		pts.append_array(_ring(_inset(r) + r * sin(a), HEIGHT - r + r * cos(a)))
	pts.append_array(_ring(_RUN * (1 + Wedge.SINK / HEIGHT), -Wedge.SINK))
	Made.shape(self, Made.hull(pts))
	var zone := Vector3(2 * _radius(), REACH + 0.8, 2 * _radius())
	Made.shape(_zone, Made.box(zone), Transform3D(Basis.IDENTITY, Vector3(0, HEIGHT + zone.y / 2, 0)))


func _round() -> float:
	return minf(0.08, HEIGHT / 2) * 0.99


# How far in the top ring is pulled for its rounded edge to meet the slope.
func _inset(r: float) -> float:
	return r * (_RUN - Vector2(HEIGHT, _RUN).length()) / HEIGHT


func _draw(m: Model) -> void:
	var hole := _radius() + 0.07
	# How far in over the flat top the ribs reach: to the plate if it is that close.
	var inward := clampf(minf(size.x, size.y) / 2 - _RUN - hole, 0.1, 0.4)
	var foot := _ring(_RUN, 0)
	var inner := _ring(-inward, HEIGHT)
	var ground := PackedVector2Array()
	var top := PackedVector2Array()
	var total := 0.0
	for i in foot.size():
		ground.push_back(Vector2(foot[i].x, foot[i].z))
		top.push_back(Vector2(inner[i].x, inner[i].z))
		total += foot[i].distance_to(foot[(i + 1) % foot.size()])
	m.add(Surf.flat([ground]), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, 0.012, 0)))
	var rib := Machined.blade(PackedVector2Array([Vector2(_RUN, 0), Vector2(0, HEIGHT), Vector2(-inward, HEIGHT), Vector2(-inward, 0)]), Machined.BAR)
	var way := Vector2(_RUN, HEIGHT)
	var line := Surf.rect(0.024, way.length() - 0.14)
	var n := 2 * Machined.steps(total, 2 * Machined.STEP)
	var i := 0
	var gone := 0.0
	for k in n:
		while gone + foot[i].distance_to(foot[(i + 1) % foot.size()]) < total * k / n:
			gone += foot[i].distance_to(foot[(i + 1) % foot.size()])
			i += 1
		var j := (i + 1) % foot.size()
		var t := (total * k / n - gone) / foot[i].distance_to(foot[j])
		var low := foot[i].lerp(foot[j], t)
		var high := inner[i].lerp(inner[j], t)
		var out := Vector3(low.x - high.x, 0, low.z - high.z).normalized()
		var at := low - out * _RUN
		m.add(rib, Paint.BLACK if k % 2 else Paint.WHITE, Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), at))
		if k % 2:
			m.add(line, Paint.RUN, Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out) * Basis(Vector3.RIGHT, atan2(HEIGHT, _RUN)) * Surf.FLAT, at + out * _RUN / 2 + Vector3(0, HEIGHT / 2 + 0.018, 0)))
	# A big one's flat top, open round the plate.
	if minf(size.x, size.y) / 2 - _RUN - inward > hole + 0.01:
		m.add(Surf.flat([top, Poly.circle(Vector2.ZERO, hole, 48)]), Paint.DECK_GREY, Transform3D(Surf.FLAT, Vector3(0, HEIGHT - 0.004, 0)))
	m.put(Surf.band(hole + 0.02, hole - 0.03, 0.05, 64), Paint.WHITE, Vector3(0, HEIGHT - 0.025, 0))


# The plate, and the spring under it, which shows as it punches.
func _draw_plate(m: Model) -> void:
	var r := _radius()
	m.add(Surf.drum(r, HEIGHT - 0.06, HEIGHT + 0.003, 0.02), Paint.WHITE)
	m.add(Surf.ring(r * 0.62, r * 0.62 - 0.035, 48), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, HEIGHT + 0.003 + Paint.OFF, 0)))
	m.add(Machined.coil(r * 0.6, 0.035, HEIGHT - 0.1 - _PUNCH, HEIGHT - 0.08, 4.5), Paint.WHITE)


func _draw_rising(m: Model) -> void:
	for k in 3:
		var hoop := Surf.ring(_radius() * 0.62, _radius() * 0.62 - 0.035, 48)
		hoop.uv.fill(Vector2(k, 0))
		m.add(hoop, Paint.RISING, Transform3D(Surf.FLAT, Vector3(0, 0.02, 0)))
