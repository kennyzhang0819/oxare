extends RefCounted
# A level being checked, in a physics world of its own, with a ball in it. go() plays steps; the shorthands read the ball.

const STEP := 1.0 / 120
const BALL := preload("res://ball/ball.tscn")

var level: Level
var node: Ball

var _tree: SceneTree
var _view := SubViewport.new()


# `from`, a point on a surface, puts the ball down there instead of on the start pad.
func _init(tree: SceneTree, on: Level, from: Variant = null) -> void:
	_tree = tree
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree.root.add_child(_view)
	level = on
	_view.add_child(level)
	node = BALL.instantiate()
	_view.add_child(node)
	node.place(Transform3D(Basis.IDENTITY, from + Vector3(0, Ball.RADIUS + 0.05, 0)) if from != null else level.start_place())


func free_world() -> void:
	_view.queue_free()


# One step with the throttle at `throttle` toward (fx, fz).
func step(throttle := 0.0, fx := 0.0, fz := -1.0) -> void:
	node.throttle = throttle
	node.heading = atan2(-fx, -fz)
	await _tree.physics_frame


func go(steps: int, throttle := 0.0, fx := 0.0, fz := -1.0) -> void:
	for i in steps:
		await step(throttle, fx, fz)


var ball: Vector3:
	get: return node.global_position
	set(v): node.global_transform = Transform3D(Basis.IDENTITY, v)

var speed: Vector3:
	get: return node.linear_velocity
	set(v): node.linear_velocity = v


# The nth piece of a kind, by class.
func piece(type: String, n := 0) -> Node3D:
	return level.find_children("*", type, true, false)[n]


# Distance along a ray to the first thing it meets, the ball aside, or INF.
func ray(from: Vector3, dir: Vector3, length: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * length, Layers.ALL, [node.get_rid()])
	var hit := level.get_world_3d().direct_space_state.intersect_ray(q)
	return from.distance_to(hit.position) if hit else INF
