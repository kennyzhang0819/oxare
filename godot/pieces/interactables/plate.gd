@tool
class_name Plate
extends Node3D
# A sprung grille in the deck that makes light when the ball or a Cell is on it, for a Wire to carry to a machine. Its
# origin is on the surface.

enum Stays { FOR_GOOD, WHILE_PRESSED, FOR_A_WHILE }

signal power_changed(level: float)

# How high its face stands, and how high when pressed.
const _UP := 0.06
const _DOWN := 0.022
const _RUN := 26.0

## Width (x) and length (z).
@export var size := Vector2(2, 2):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)
## How long it stays lit once pressed.
@export var stays := Stays.FOR_GOOD
## For a while: seconds after it is let go. Its frame of light runs out as they pass.
@export_range(0.5, 30, 0.5, "or_greater", "suffix:s") var seconds := 4.0

var power := 0.0

var _face: MeshInstance3D
var _reach := 0.0
var _filling := false

@onready var _zone: Area3D = $Zone


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())


func is_pressed() -> bool:
	return _zone.has_overlapping_bodies()


func _physics_process(delta: float) -> void:
	var pressed := is_pressed()
	var whole := _whole()
	# A touch is enough to fill it, however fast the ball passes, unless it has to be held down.
	_filling = pressed or _filling and _reach < whole and stays != Stays.WHILE_PRESSED
	if _filling:
		_reach = move_toward(_reach, whole, _RUN * delta)
	elif stays == Stays.FOR_A_WHILE:
		_reach = move_toward(_reach, 0, whole / seconds * delta)
	elif stays == Stays.WHILE_PRESSED:
		_reach = move_toward(_reach, 0, _RUN * delta)
	if _reach >= whole:
		_set_power(1)
	elif _reach == 0 or stays == Stays.WHILE_PRESSED and not pressed:
		_set_power(0)
	_face.position.y = move_toward(_face.position.y, _DOWN if pressed or power and stays == Stays.FOR_GOOD else _UP, delta * 0.8)
	_face.set_instance_shader_parameter(&"reach", _reach + (0.3 if _reach > 0 else 0.0))
	# A Cell pushed onto it is held to its middle.
	for body in _zone.get_overlapping_bodies():
		if body is Cell:
			body.settle(global_position)


func _set_power(to: float) -> void:
	if to != power:
		power = to
		power_changed.emit(power)


# Round its frame.
func _whole() -> float:
	return 2 * (size.x + size.y)


func _build() -> void:
	Made.clear(self)
	Made.clear(_zone)
	Made.shape(_zone, Made.box(Vector3(size.x - 0.3, 0.9, size.y - 0.3)), Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)))
	_face = Made.mesh(self, Model.shared("plate %s" % size, _draw), Transform3D(Basis.IDENTITY, Vector3(0, _UP, 0)))
	Made.mesh(self, Model.shared("plate bed %s" % size, func(m: Model) -> void:
		m.add(Surf.rect(size.x, size.y), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, Paint.LAYER, 0)))))


func _draw(m: Model) -> void:
	var line := 0.07
	var gone := 0.0
	for side in 4:
		var long := size[side % 2]
		var strip := Surf.box(Vector3(long, _UP - 0.01, line))
		for i in strip.pos.size():
			strip.uv[i] = Vector2(gone + long / 2 + strip.pos[i].x, 0)
		var b := Basis(Vector3.UP, side * PI / 2)
		m.add(strip, Paint.POWER, Transform3D(b, b * Vector3(0, 0, (size[1 - side % 2] - line) / 2) - Vector3(0, _UP / 2 - 0.006, 0)))
		gone += long
	var inside := size - Vector2.ONE * (2 * line + 0.12)
	var n := Machined.steps(inside.x, 0.2)
	for k in n:
		var wide := inside.x / n
		m.put(Surf.box(Vector3(wide - 0.07, _UP - 0.01, inside.y)), Paint.WHITE, Vector3((k + 0.5) * wide - inside.x / 2, -_UP / 2 + 0.006, 0))
