@tool
@abstract
class_name SlidingPiece
extends AnimatableBody3D
# Something on a track along its own x, a slot in the deck with light in it: the ball shoves it along and it slows by
# itself once let go. Its origin is the middle of the track, on the surface.

const FEEL: Feel = preload("res://ball/feel.tres")
# Seconds after the ball last touched it before it is slowed: the ball bounces on and off what it pushes.
const _GRACE := 0.3

## Length of the track, block and all.
@export_range(1, 60, 0.5, "or_greater") var track := 8.0:
	set(v):
		track = v
		Made.again(self)
## Where on the track it starts, from the middle.
@export_range(-30, 30, 0.5, "or_greater", "or_less") var offset := 0.0:
	set(v):
		offset = v
		Made.again(self)

var _since_pushed := INF

@onready var block: RigidBody3D = $Block
@onready var _slider: SliderJoint3D = $Slider


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())


# How far its middle can go either way.
func play() -> float:
	return maxf(0, (track - _block_size().x) / 2)


func _physics_process(delta: float) -> void:
	_since_pushed += delta
	for b in block.get_colliding_bodies():
		if b is Ball:
			_since_pushed = 0
	var speed := block.linear_velocity.length()
	if _since_pushed >= _GRACE and speed > 1e-6:
		# No more than stops it in this step.
		block.apply_central_force(block.linear_velocity * (-block.mass * minf(FEEL.slide_drag + FEEL.slide_friction / speed, 1 / delta)))


func _build() -> void:
	Made.clear(self)
	Made.clear(block)
	block.top_level = false
	block.transform = Transform3D(Basis.IDENTITY, Vector3(clampf(offset, -play(), play()), _lift(), 0))
	_dress(block)
	Made.mesh(self, Model.shared("track %s" % track, _draw_track), Transform3D.IDENTITY, false)
	if Engine.is_editor_hint():
		_draw_ends()
		return
	block.mass = FEEL.slide_mass
	# On a track along a world axis the other five ways are locked outright, which no push can bend.
	var way := global_basis.x.abs()
	if not Mover.carries(self):
		for axis: int in [0, 2]:
			if way[axis] > 0.99999:
				block.axis_lock_linear_x = axis != 0
				block.axis_lock_linear_y = true
				block.axis_lock_linear_z = axis != 2
				block.axis_lock_angular_x = true
				block.axis_lock_angular_y = true
				block.axis_lock_angular_z = true
	var at := block.position
	block.top_level = true
	_slider.position = at
	_slider.set_param(SliderJoint3D.PARAM_LINEAR_LIMIT_LOWER, -play() - at.x)
	_slider.set_param(SliderJoint3D.PARAM_LINEAR_LIMIT_UPPER, play() - at.x)
	_slider.node_a = ^".."
	_slider.node_b = ^"../Block"


func _draw_track(m: Model) -> void:
	var flat := func(layer: int) -> Transform3D: return Transform3D(Surf.FLAT, Vector3(0, Paint.OFF + layer * Paint.LAYER, 0))
	m.add(Surf.patch(Poly.round_rect(track, 0.2, 0.1)), Paint.BLACK, flat.call(0))
	m.add(Surf.rect(track - 0.2, 0.03), Paint.LIGHT, flat.call(1))


# In the editor: the block's outline at both ends of its track.
func _draw_ends() -> void:
	var size := _block_size()
	for x: float in [-play(), play()]:
		Made.mesh(self, Guide.box(size), Transform3D(Basis.IDENTITY, Vector3(x, size.y / 2 + 0.02, 0)), false)


@abstract func _block_size() -> Vector3


# How far off the surface its origin rides.
@abstract func _lift() -> float


@abstract func _dress(body: RigidBody3D) -> void
