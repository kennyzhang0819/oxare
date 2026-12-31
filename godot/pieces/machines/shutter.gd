@tool
class_name Shutter
extends Machine
# A gate of upright blades across the way, dark and shut until it has light: then its blades sink into the deck one after
# another. Its origin is the middle of it, on the surface; the way through runs along z.

const _THICK := 0.3
const _SECONDS := 0.45
# How many blades are on their way down at once.
const _WAVE := 6.0

## Width (x) and height.
@export var size := Vector2(4, 1.8):
	set(v):
		size = v.max(Vector2(1, 0.5))
		Made.again(self)

## Its circuit's colour: give what belongs together the same.
@export var hue := Paint.Hue.LIGHT:
	set(v):
		hue = v
		Made.again(self)

var _blades: Array[MeshInstance3D] = []
var _line: MeshInstance3D
var _open := 0.0

@onready var _wall: AnimatableBody3D = $Wall


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(delta: float) -> void:
	var was := _open
	_open = _toward(_open, _SECONDS, delta)
	if _open == was:
		return
	for k in _blades.size():
		_blades[k].position.y = -_sunk(k)
	_wall.position.y = -(size.y + 0.2) * smoothstep(0.2, 0.9, _open)
	_line.set_instance_shader_parameter(&"reach", _open * (size.x + 0.4))


# It is all the way down.
func is_open() -> bool:
	return _open >= 1


# How far one of its blades is down.
func _sunk(k: int) -> float:
	var share := clampf((_open * (_blades.size() + _WAVE) - k) / _WAVE, 0, 1)
	return smoothstep(0, 1, share) * (size.y + 0.05)


func _build() -> void:
	Made.clear(self)
	Made.clear(_wall)
	_blades.clear()
	Made.mesh(self, Model.shared("shutter %s" % size, _draw))
	_line = Made.mesh(self, Model.shared("shutter line %s" % size, _draw_line))
	_line.set_instance_shader_parameter(&"hue", hue)
	var n := Machined.steps(size.x - 0.3)
	var blade := Model.shared("shutter blade %s" % size.y, func(m: Model) -> void:
		m.put(Surf.rounded_box(Vector3(0.05, size.y - 0.1, _THICK), 0.02, 1), Paint.IRON, Vector3(0, (size.y - 0.1) / 2, 0))
		m.put(Surf.rounded_box(Vector3(0.09, 0.07, _THICK), 0.02, 1), Paint.POWER, Vector3(0, size.y - 0.1, 0)))
	for k in n + 1:
		var x := lerpf(-1, 1, float(k) / n) * (size.x - 0.3) / 2
		_blades.append(Made.mesh(self, blade, Transform3D(Basis(Vector3.UP, deg_to_rad(38)), Vector3(x, 0, 0))))
		_blades[-1].set_instance_shader_parameter(&"hue", hue)
	Made.shape(_wall, Made.box(Vector3(size.x, size.y, _THICK), 0.03), Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, 0)))


# The slot it sinks into, and a post at either end.
func _draw(m: Model) -> void:
	m.add(Surf.rect(size.x, _THICK + 0.12), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, Paint.LAYER, 0)))
	for side: float in [-1.0, 1.0]:
		m.put(Surf.rounded_box(Vector3(0.14, 0.16, _THICK + 0.2), 0.03, 1), Paint.BLACK, Vector3(side * (size.x / 2 + 0.05), 0.06, 0))


func _draw_line(m: Model) -> void:
	for z: float in [-1.0, 1.0]:
		var strip := Surf.rect(size.x, 0.04)
		for i in strip.pos.size():
			strip.uv[i] = Vector2(strip.pos[i].x + size.x / 2, 0)
		m.add(strip, Paint.POWER, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, z * (_THICK / 2 + 0.03))))
