@tool
class_name Bean
extends Path3D
# A coil spring wound round a black capsule, running along its curve: out and back, easing to rest at each end, or with
# the curve closed, round and round. It knocks the ball away.

const RADIUS := 0.5
# How far its underside floats over the curve.
const _LIFT := 0.05
const _EASE := 1.5
const _KICK := 0.5

## From tip to tip.
@export_range(1, 10, 0.1, "or_greater") var length := 2.0:
	set(v):
		length = maxf(v, 2 * RADIUS)
		Made.again(self)
## Units a second.
@export_range(0.1, 20, 0.1, "or_greater") var speed := 6.0
## Seconds it waits at each end.
@export_range(0, 10, 0.1, "or_greater", "suffix:s") var wait := 0.0
## Seconds into its round it begins.
@export_range(0, 60, 0.1, "or_greater", "suffix:s") var head_start := 0.0
## Turns with the curve, instead of always lying the way it set off.
@export var follows_curve := false:
	set(v):
		follows_curve = v
		Made.again(self)
## Degrees it lies turned from the way it runs. At 90 it rolls broadside on.
@export_range(-180, 180, 1, "suffix:°") var turn := 0.0:
	set(v):
		turn = v
		Made.again(self)

var _was: Vector3
var _velocity: Vector3

@onready var _follow: PathFollow3D = $Follow
@onready var _body: AnimatableBody3D = $Follow/Body


func _init() -> void:
	if curve == null:
		curve = Curve3D.new()
		curve.add_point(Vector3.ZERO)
		curve.add_point(Vector3(0, 0, -12))


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		curve_changed.connect(_build)
		return
	set_physics_process(true)
	_run()
	_was = _body.global_position


func _physics_process(delta: float) -> void:
	_velocity = (_body.global_position - _was) / delta
	_was = _body.global_position


func _run() -> void:
	var total := curve.get_baked_length()
	if total < 1e-3:
		return
	var tween := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if curve.closed:
		tween.tween_property(_follow, ^"progress", total, total / speed).from(0.0)
	else:
		_follow.loop = false
		# Speeding up from rest and slowing to it take twice as long as going that far at full speed.
		var e := minf(total / 2, _EASE)
		for way: Array in [[0.0, total, e], [total, 0.0, -e]]:
			if wait > 0:
				tween.tween_interval(wait)
			tween.tween_property(_follow, ^"progress", way[0] + way[2], 2 * e / speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			if total > 2 * e:
				tween.tween_property(_follow, ^"progress", way[1] - way[2], (total - 2 * e) / speed)
			tween.tween_property(_follow, ^"progress", way[1], 2 * e / speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if head_start > 0:
		tween.custom_step(head_start)


func _build() -> void:
	Made.clear(_body)
	_follow.rotation_mode = PathFollow3D.ROTATION_Y if follows_curve else PathFollow3D.ROTATION_NONE
	_follow.v_offset = 0
	var way := Vector3.FORWARD
	if not follows_curve and curve.point_count > 1:
		way = curve.sample_baked(0.1) - curve.sample_baked(0)
	# Laid flat first, then turned to its way: the short way round would roll its pattern.
	_body.transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z) + deg_to_rad(turn)) * Basis(Vector3.RIGHT, -PI / 2), Vector3(0, RADIUS + _LIFT, 0))
	Made.mesh(_body, Model.shared("bean %s" % length, _draw))
	Made.shape(_body, Made.capsule(RADIUS, length))


func _draw(m: Model) -> void:
	m.add(_skin(0.13), Paint.BLACK)
	var wire := 0.042
	var pts := PackedVector3Array()
	var turns := roundf((length - 0.1) / 0.19)
	var n := int(turns * 30)
	for k in n + 1:
		var y := lerpf(-length / 2 + 0.08, length / 2 - 0.08, float(k) / n)
		var a := turns * TAU * k / n
		var r := _radius_at(y) - wire
		pts.push_back(Vector3(sin(a) * r, y, cos(a) * r))
	m.add(Machined.bent(pts, wire), Paint.WHITE)
	for s: float in [-1.0, 1.0]:
		m.add(Surf.drum(0.25, minf(s * (length / 2 - 0.1), s * length / 2), maxf(s * (length / 2 - 0.1), s * length / 2), 0.045, 32), Paint.WHITE)
	m.put(Surf.tube_side(RADIUS - 0.12, 0.035, 48), Paint.LIGHT, Vector3.ZERO)


func _radius_at(y: float) -> float:
	var past := maxf(0, absf(y) - (length / 2 - RADIUS))
	return sqrt(maxf(0, RADIUS * RADIUS - past * past))


# Its skin, `under` it by so much.
func _skin(under: float) -> Surf:
	var prof := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		for k in 13:
			var a := PI / 2 * (k / 12.0 if side > 0 else 1 - k / 12.0)
			prof.push_back(Vector2(cos(a) * (RADIUS - under), side * (length / 2 - RADIUS + sin(a) * (RADIUS - under))))
	return Surf.revolve(prof, 48)


# Knocks the ball straight out from its axis.
func struck_by(ball: Ball) -> void:
	var up := _body.global_basis.y
	var off := ball.global_position - _body.global_position
	var half := length / 2 - RADIUS
	var out := off - up * clampf(off.dot(up), -half, half)
	ball.throw(out.normalized(), _velocity, Ball.FEEL.bumper_bounce, _KICK)
