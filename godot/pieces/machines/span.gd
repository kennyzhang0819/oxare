@tool
class_name Span
extends Machine
# A bridge lying in pieces below a gap until it has light: then its slats rise and turn level one after another, from its
# near end (+z) to its far one. Its origin is the middle of it, at the surface of what it joins.

const _THICK := 0.16
const _DOWN := 2.2
# Seconds from one slat to the next, and for one to rise.
const _NEXT := 0.07
const _RISE := 0.45

## Width (x) and length (z).
@export var size := Vector2(3, 6):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)

var _slats: Array[MeshInstance3D] = []
var _lines: MeshInstance3D
var _time := 0.0
var _deck: CollisionShape3D

@onready var _body: StaticBody3D = $Deck


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())


# All of it is level, for the ball to cross.
func is_whole() -> bool:
	return _time >= _whole()


# Seconds for all of it.
func _whole() -> float:
	return (_slats.size() - 1) * _NEXT + _RISE


func _physics_process(delta: float) -> void:
	var was := _time
	_time = move_toward(_time, _whole() if power >= 1 else 0.0, delta)
	if _time != was:
		_pose()


# The ball can roll on as much of it as is level.
func _pose() -> void:
	var level := 0
	for k in _slats.size():
		var share := smoothstep(0, 1, clampf((_time - k * _NEXT) / _RISE, 0, 1))
		_slats[k].transform = _place(k, share)
		if share > 0.98:
			level = k + 1
	var long := size.y * level / _slats.size()
	_deck.disabled = level == 0
	if level:
		# On over the rounded edges it meets, or the ball would drop into them.
		var over := Platform.LIP + 0.04
		var far := over if level == _slats.size() else 0.0
		_deck.shape.size = Vector3(size.x, _THICK, long + over + far)
		_deck.position = Vector3(0, -_THICK / 2, (size.y - long + over - far) / 2)
	_lines.set_instance_shader_parameter(&"reach", long + (0.3 if level else 0.0))
	_lines.visible = level > 0


func _place(k: int, up: float) -> Transform3D:
	var pitch := size.y / _slats.size()
	var low := 1 - up
	return Transform3D(Basis(Vector3.RIGHT, low * 1.35), Vector3(0, -low * _DOWN, size.y / 2 - (k + 0.5) * pitch))


func _build() -> void:
	Made.clear(self)
	Made.clear(_body)
	_slats.clear()
	var n := Machined.steps(size.y, 0.5)
	var slat := Model.shared("span %s" % size, _draw.bind(size.y / n - 0.07))
	for k in n:
		_slats.append(Made.mesh(self, slat))
	_lines = Made.mesh(self, Model.shared("span lines %s" % size, _draw_lines))
	_deck = Made.shape(_body, Made.box(Vector3(size.x, _THICK, size.y), 0.03))
	_time = _whole() if Engine.is_editor_hint() else 0.0
	_pose()


func _draw(m: Model, wide: float) -> void:
	m.put(Surf.rounded_box(Vector3(size.x - 0.24, _THICK, wide), 0.03, 1), Paint.WHITE, Vector3(0, -_THICK / 2, 0))
	for x: float in [-1.0, 1.0]:
		m.put(Surf.rounded_box(Vector3(0.1, _THICK, wide + 0.05), 0.02, 1), Paint.BLACK, Vector3(x * (size.x / 2 - 0.05), -_THICK / 2, 0))


func _draw_lines(m: Model) -> void:
	for x: float in [-1.0, 1.0]:
		var line := Surf.rect(0.035, size.y)
		for i in line.pos.size():
			line.uv[i] = Vector2(line.pos[i].y + size.y / 2, 0)
		m.add(line, Paint.POWER, Transform3D(Surf.FLAT, Vector3(x * (size.x / 2 - 0.05), Paint.OFF, 0)))
