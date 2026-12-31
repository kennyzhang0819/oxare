@tool
class_name Mover
extends Path3D
# Carries whatever is put under it as a child along its curve, coming to rest at each point: out and back, or with the
# curve closed, round and round. Loose props under it just start there, and ride by lying on what moves.

## Top speed, in units a second.
@export_range(0.1, 20, 0.1, "or_greater") var speed := 3.0
## Seconds it waits at each point.
@export_range(0, 10, 0.1, "or_greater", "suffix:s") var wait := 0.0
## Seconds into its round it begins.
@export_range(0, 60, 0.1, "or_greater", "suffix:s") var head_start := 0.0

# Where each child stands with the ride at its first point, and how far along it is.
var _homes := {}
var _at := 0.0


# Whether a node is under something that moves it about.
static func carries(n: Node) -> bool:
	var up := n.get_parent()
	while up:
		if up is Mover or up is Rig or up is Turntable:
			return true
		up = up.get_parent()
	return false


func _init() -> void:
	if curve == null:
		curve = Curve3D.new()
		curve.add_point(Vector3.ZERO)
		curve.add_point(Vector3(0, 0, -12))


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for n in get_children():
		if n is Node3D:
			_homes[n] = n.position
	var stops := _stops()
	if stops.size() < 2 or stops[-1] < 1e-3:
		return
	if not curve.closed:
		for k in range(stops.size() - 2, -1, -1):
			stops.push_back(stops[k])
	var tween := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for k in stops.size() - 1:
		if wait > 0:
			tween.tween_interval(wait)
		# An eased leg peaks at half pi times its mean speed.
		tween.tween_method(_carry, stops[k], stops[k + 1], absf(stops[k + 1] - stops[k]) / speed * (PI / 2))
	_carry(0)
	if head_start > 0:
		tween.custom_step(head_start)
	# What is loose starts where the ride does, then lies on it by its own weight.
	var start := global_basis * _shift(_at)
	for n: Node3D in _homes.keys():
		if n is RigidBody3D:
			_homes.erase(n)
			n.top_level = true
		for part: RigidBody3D in n.find_children("*", "RigidBody3D", true, false):
			if part.top_level:
				part.global_position += start


# How far along the curve each of its points is, and with it closed, the first one again.
func _stops() -> PackedFloat64Array:
	var out := PackedFloat64Array([0.0])
	var n := curve.point_count
	for k in (n if curve.closed else n - 1):
		var leg := Curve3D.new()
		leg.add_point(curve.get_point_position(k), Vector3.ZERO, curve.get_point_out(k))
		leg.add_point(curve.get_point_position((k + 1) % n), curve.get_point_in((k + 1) % n))
		out.push_back(out[-1] + leg.get_baked_length())
	return out


func _shift(offset: float) -> Vector3:
	return curve.sample_baked(offset) - curve.get_point_position(0)


func _carry(offset: float) -> void:
	_at = offset
	for n: Node3D in _homes:
		n.position = _homes[n] + _shift(offset)


# Everywhere it carries things, as shifts in the world from where they stand.
func reach() -> AABB:
	var out := AABB()
	for v in curve.get_baked_points():
		out = out.expand(global_basis * (v - curve.get_point_position(0)))
	return out


func _get_configuration_warnings() -> PackedStringArray:
	return ["It carries its children: put a Slab, and whatever rides on it, under it."] if get_child_count() == 0 else []
