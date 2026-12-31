@tool
class_name Level
extends Node3D
# A level: a scene of this node with pieces under it, built in the editor. It welds its platforms into one floor, says
# where the ball starts, keeps its goal shut until its lamps are lit, and tells when it is finished. Run by itself (F6) it
# is played at once.

signal finished
# One of its lamps is lit.
signal lamps_changed

# How far under the lowest thing in it a fallen ball turns up again.
const _FALL := 7.0
# How brightly its platforms' edges glow with none of its lamps lit, of 1 with all.
const _ASLEEP := 0.3

## A few words shown as it opens, if it brings something new.
@export var hint := ""

var lamps := 0
var lit := 0

var _awake := 1.0

@onready var _start: Start = _find("Start")


func _ready() -> void:
	if Engine.is_editor_hint():
		add_child(load("res://world/world.tscn").instantiate(), false, INTERNAL_MODE_FRONT)
		child_order_changed.connect(update_configuration_warnings)
		return
	if get_tree().current_scene == self:
		# By its path: scripts run from the command line compile this one before there are autoloads to name.
		get_node(^"/root/Game").play.call_deferred(scene_file_path)
		return
	_gravity()
	Ball.FEEL.changed.connect(_gravity)
	_weld()
	_add_bottom()
	var goal: Goal = _find("Goal")
	if goal:
		goal.reached.connect(finished.emit)
	var all := find_children("*", "Lamp", true, false)
	lamps = all.size()
	if goal and lamps:
		goal.shut()
	_wake(_ASLEEP if lamps else 1.0)
	for lamp: Lamp in all:
		lamp.touched.connect(_on_lamp_lit.bind(goal))


func _on_lamp_lit(goal: Goal) -> void:
	lit += 1
	lamps_changed.emit()
	create_tween().tween_method(_wake, _awake, lerpf(_ASLEEP, 1, float(lit) / lamps), 1.2)
	if lit == lamps and goal:
		goal.open()


# How brightly the platforms' edges glow.
func _wake(share: float) -> void:
	_awake = share
	RenderingServer.global_shader_parameter_set(&"style_awake", share)


# Where a ball starts, and the way the player looks from there.
func start_place() -> Transform3D:
	return _start.ball_place() if _start else Transform3D(Basis.IDENTITY, Vector3(0, 2, 0))


func _find(type: String) -> Node:
	var found := find_children("*", type, true, false)
	return found[0] if not found.is_empty() else null


func _gravity() -> void:
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, Ball.FEEL.gravity)


# Every platform that lies level and still, in one body: side by side each edge would be a bump.
func _weld() -> void:
	var welded := FloorMesh.new()
	for p: Platform in find_children("*", "Platform", true, false):
		if p.is_welded():
			welded.add(p, global_transform.affine_inverse() * p.global_transform)
	var body := StaticBody3D.new()
	body.name = "Floor"
	body.collision_layer = Layers.FLOOR
	body.collision_mask = 0
	Made.child(self, body)
	welded.weld().shape_into(body)


# Whatever falls through the bottom is told so.
func _add_bottom() -> void:
	var area := Area3D.new()
	area.name = "Bottom"
	area.collision_layer = 0
	area.collision_mask = Layers.BALL | Layers.PROP
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	area.add_child(shape)
	area.position.y = bounds().position.y - _FALL
	Made.child(self, area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body.has_method(&"fell_out"):
			body.fell_out())


# The box round everything in it, and everywhere its movers carry it, in its own space.
func bounds() -> AABB:
	var out := AABB()
	var first := true
	for v: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var box := v.global_transform * v.get_aabb()
		var up := v.get_parent()
		while up and up != self:
			if up is Mover or up is Rig:
				var way: AABB = up.reach()
				box = box.merge(AABB(box.position + way.position, box.size)).merge(AABB(box.position + way.end, box.size))
			up = up.get_parent()
		out = box if first else out.merge(box)
		first = false
	return global_transform.affine_inverse() * out


func _get_configuration_warnings() -> PackedStringArray:
	var out := PackedStringArray()
	for type: String in ["Start", "Goal"]:
		var n := find_children("*", type).size()
		if n != 1:
			out.append("A level needs one %s; this has %d." % [type, n])
	return out
