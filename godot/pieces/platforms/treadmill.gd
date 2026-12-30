@tool
class_name Treadmill
extends Platform
# A frame of floor round turning rods that carry the ball toward the far end (-z).

const FEEL: Feel = preload("res://ball/feel.tres")
const _IN := 0.7
const _PITCH := 0.95
const _GAP := 0.04
const _TILE := 1.5
# The opening eases down to the rods' tops over this far, though it is drawn square: the ball would park against a square
# edge.
const _EASE := 0.2
const _EASE_DROP := 0.05
const _TOP := 0.045

## Width (x) and length (z), in units.
@export var size := Vector2(8, 8):
	set(v):
		size = v.max(Vector2(2, 2))
		Made.again(self)

# The opening's half sizes, and each rod's place along it, radius and half length. Whatever their size, their tops lie
# just under the surface.
var _open: Vector2
var _rods: PackedFloat64Array
var _r: float
var _half: float
var _belt: MeshInstance3D
var _travel := 0.0


func _ready() -> void:
	super()
	set_process(not Engine.is_editor_hint())


func _process(delta: float) -> void:
	_travel += FEEL.belt_speed * delta
	_belt.set_instance_shader_parameter(&"travel", _travel)


func _build() -> void:
	_open = size / 2 - Vector2(_IN, _IN)
	var n := maxi(1, roundi((2 * _open.y) / _PITCH))
	var pitch := (2 * _open.y) / n
	_rods.clear()
	for i in n:
		_rods.push_back(-_open.y + pitch * (i + 0.5))
	_r = minf(THICKNESS - _GAP, pitch - _GAP) / 2
	_half = _open.x - 0.02
	super()
	_add_rods()
	if not FEEL.changed.is_connected(_run):
		FEEL.changed.connect(_run)
	_run()


func _shaped() -> PlatformMesh:
	var m := PlatformMesh.new(size.x, size.y)
	m.open = _IN
	return m


func _wear(made: PlatformMesh) -> void:
	super(made)
	# The opening's walls, a dark box seen from inside, and the rods in it: all one mesh, turned by its material.
	Made.mesh(self, Model.drawn(func(m: Model) -> void: m.put(Surf.box(Vector3(2 * _open.x, THICKNESS, 2 * _open.y)).turned(), Paint.BLACK, Vector3(0, -THICKNESS / 2, 0))))
	var rod := Surf.tube_side(_r, 2 * _half, 48)
	for i in rod.uv.size():
		rod.uv[i].y = 1 - (1 - rod.uv[i].y) * 2 * _half / _TILE
	var all := Surf.new()
	var spin := PackedVector2Array()
	for z in _rods:
		all.append(rod, Transform3D(Surf.ALONG_X, Vector3(0, -_r - _TOP, z)))
		spin.resize(all.pos.size())
		for i in range(all.pos.size() - rod.pos.size(), all.pos.size()):
			spin[i] = Vector2(z, _r)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = all.pos
	arrays[Mesh.ARRAY_NORMAL] = all.normal
	arrays[Mesh.ARRAY_TEX_UV] = all.uv
	arrays[Mesh.ARRAY_TEX_UV2] = spin
	arrays[Mesh.ARRAY_INDEX] = all.idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Paint.BELT)
	_belt = Made.mesh(self, mesh)


# Each rod is a body of its own, still, with a turning surface; so is the slope at each end that takes the ball on and
# off them, with a running one.
func _add_rods() -> void:
	for z in _rods:
		_runner(Made.cylinder(_r, 2 * _half), Transform3D(Surf.ALONG_X, Vector3(0, -_r - _TOP, z)))
	for side: float in [1.0, -1.0]:
		var pts := PackedVector3Array()
		for x: float in [1.0, -1.0]:
			for low: float in [0.0, 0.3]:
				pts.push_back(Vector3(x * _open.x, -_EASE_DROP - low, side * _open.y))
				pts.push_back(Vector3(x * (_open.x + _EASE), -low, side * (_open.y + _EASE)))
		_runner(Made.hull(pts), Transform3D.IDENTITY)


func _runner(shape: Shape3D, at: Transform3D) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = Layers.SOLID
	b.collision_mask = 0
	b.transform = at
	b.add_to_group(&"rod" if shape is CylinderShape3D else &"slope")
	Made.child(self, b)
	Made.shape(b, shape)


func _run() -> void:
	for b in get_children(true):
		if b is StaticBody3D and b.is_in_group(&"rod"):
			b.constant_angular_velocity = -global_basis.x * FEEL.belt_speed / _r
		elif b is StaticBody3D and b.is_in_group(&"slope"):
			b.constant_linear_velocity = -global_basis.z * FEEL.belt_speed


# How it carries what stands on it.
func carry() -> Vector3:
	return -global_basis.z * FEEL.belt_speed


func _lay(on: FloorMesh) -> void:
	var edge := Poly.rect(size.x, size.y)
	var hole := Poly.rect(2 * _open.x, 2 * _open.y)
	var brink := Poly.rect(2 * (_open.x + _EASE), 2 * (_open.y + _EASE))
	for i: int in [1, 3]:
		var j := (i + 1) % 4
		var slope := flat_loop(PackedVector2Array([brink[i], brink[j]]))
		slope.append_array(flat_loop(PackedVector2Array([hole[j], hole[i]]), -_EASE_DROP))
		on.lay([slope], edge)
	for region in Poly.cut_region(edge, [brink]):
		var loops: Array[PackedVector3Array] = []
		for loop: PackedVector2Array in region:
			loops.append(flat_loop(loop))
		on.lay(loops, edge)
