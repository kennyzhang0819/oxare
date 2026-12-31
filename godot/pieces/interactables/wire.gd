@tool
class_name Wire
extends PathPiece
# A cable along its curve that carries light from what makes it to the machines that run on it. Light runs down it, and
# only when that gets there does a machine have it; gone at one end, it is gone at the other at once.

# Units a second.
const _RUN := 90.0
const _THICK := 0.036

## What makes its light: a Star, a Plate or a Winch.
@export var from: Node3D
## What runs on it. A machine more than one wire goes to needs all of them.
@export var to: Array[Node3D] = []
## Its circuit's colour: give what belongs together the same.
@export var hue := Paint.Hue.LIGHT:
	set(v):
		hue = v
		Made.again(self)
## Lies on the deck in a black channel, instead of hanging.
@export var lies := true:
	set(v):
		lies = v
		Made.again(self)

var _cable: MeshInstance3D
var _long := 0.0
var _reach := 0.0
var _carried := 0.0


func _ready() -> void:
	super()
	set_physics_process(false)
	if Engine.is_editor_hint() or from == null:
		return
	from.connect(&"power_changed", func(_level: float) -> void: set_physics_process(true))
	for machine in to:
		machine.feed.call_deferred(self, 0.0)


func _physics_process(delta: float) -> void:
	var level: float = from.power
	if level < _carried:
		_carry(level)
	_reach = move_toward(_reach, level * _long, _RUN * (delta if level * _long > _reach else 3 * delta))
	_cable.set_instance_shader_parameter(&"reach", _reach + (0.3 if _reach > 0 else 0.0))
	if is_equal_approx(_reach, level * _long):
		_carry(level)
		set_physics_process(false)


func _carry(level: float) -> void:
	if level == _carried:
		return
	_carried = level
	for machine in to:
		machine.feed(self, level)


func _make() -> void:
	var rings := PathRings.along(curve, corner_radius)
	if rings.size() < 2:
		return
	_long = lengths(rings)[-1]
	_cable = Made.mesh(self, Model.drawn(func(m: Model) -> void:
		m.add(Machined.lengthwise(rings, _THICK, 0, 6), Paint.WIRE)), Transform3D.IDENTITY, not lies)
	_cable.set_instance_shader_parameter(&"hue", hue)
	if lies:
		Made.mesh(self, Model.drawn(func(m: Model) -> void:
			m.add(Surf.smooth(Geo.sweep_strip(beside(rings, 0, Paint.OFF), PackedVector2Array([Vector2(-0.09, 0), Vector2(0.09, 0)]))), Paint.BLACK)), Transform3D.IDENTITY, false)


func _get_configuration_warnings() -> PackedStringArray:
	return ["Set From to the star, plate or winch that lights it, and To to what it runs."] if from == null or to.is_empty() else []
