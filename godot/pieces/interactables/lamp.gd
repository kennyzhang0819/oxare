@tool
class_name Lamp
extends AnimatableBody3D
# A street lamp over a ring in the deck, out until the ball rolls through the ring. Then light runs up its post, and it
# stays lit, and the ball comes back to it when it falls. A level's Goal opens once every lamp in it is lit, and a Wire can
# carry a lamp's light on. Its origin is the middle of the ring, on the surface; the post stands on its right (+x).

# The ball has lit it.
signal touched
# Its light has reached the lantern, and what a Wire carries on.
signal power_changed(level: float)

const RADIUS := 1.1
const _HEIGHT := 3.4
const _POST := 1.8
const _BEND := 0.9
const _LANTERN := 2.6
# Units a second.
const _CLIMB := 12.0

var power := 0.0

var _line: MeshInstance3D
var _pool: MeshInstance3D
var _lit := false

@onready var _zone: Area3D = $Zone
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	Made.mesh(self, Model.shared("lamp", _draw))
	_line = Made.mesh(self, Model.shared("lamp line", _draw_line))
	_pool = Made.mesh(self, Model.shared("lamp pool", func(m: Model) -> void:
		m.add(Surf.revolve(PackedVector2Array([Vector2(RADIUS, 0.02), Vector2(0.16, _LANTERN - 0.2)]), 48), Paint.POOL)), Transform3D.IDENTITY, false)
	Made.shape(self, Made.cylinder(0.12, _HEIGHT), Transform3D(Basis.IDENTITY, Vector3(_POST, _HEIGHT / 2, 0)))
	_show(0)
	_zone.body_entered.connect(func(ball: Ball) -> void:
		light()
		# Not where something will have carried it off.
		if not Mover.carries(self):
			ball.come_back_to(global_position + Vector3.UP * (Ball.RADIUS + 0.3)))


func light() -> void:
	if _lit:
		return
	_lit = true
	touched.emit()
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(_show, 0.0, _long(), _long() / _CLIMB)
	t.tween_callback(func() -> void:
		power = 1
		power_changed.emit(power))
	t.tween_method(_glow, 2.2, 1.0, 0.5).set_trans(Tween.TRANS_SINE)


func _show(reach: float) -> void:
	_line.set_instance_shader_parameter(&"reach", reach)
	if reach < _long():
		_glow(0)


func _glow(share: float) -> void:
	_light.light_energy = 1.6 * share
	_pool.set_instance_shader_parameter(&"reach", share)


# How far its light goes: half round the ring, over to the post, up it and along to the lantern.
static func _long() -> float:
	return PI * RADIUS + (_POST - RADIUS) + (_HEIGHT - _BEND) + PI / 2 * _BEND + (_POST - _BEND) + (_HEIGHT - _LANTERN) + 0.1


static func _way() -> PackedVector3Array:
	var out := PackedVector3Array([Vector3(_POST, 0, 0), Vector3(_POST, _HEIGHT - _BEND, 0)])
	for k in range(1, 13):
		var a := PI / 2 * k / 12
		out.push_back(Vector3(_POST - _BEND + cos(a) * _BEND, _HEIGHT - _BEND + sin(a) * _BEND, 0))
	out.append_array([Vector3(0.12, _HEIGHT, 0), Vector3(0.03, _HEIGHT - 0.03, 0), Vector3(0, _HEIGHT - 0.12, 0), Vector3(0, _LANTERN + 0.3, 0)])
	return out


static func _draw(m: Model) -> void:
	m.frame = Transform3D(Basis.IDENTITY, Vector3(_POST, 0, 0))
	m.add(Surf.drum(0.26, 0, Machined.FOOT, 0.025), Paint.BLACK)
	m.frame = Transform3D(Basis.IDENTITY, Vector3(0, _LANTERN, 0))
	Machined.rods_round(m, 0.2, -0.24, 0.24, 8)
	for y: float in [-0.24, 0.24]:
		m.put(Machined.hoop(0.2, 0.026, 32), Paint.WHITE, Vector3(0, y, 0))
	m.add(Surf.drum(0.15, 0.24, 0.32, 0.02, 32), Paint.BLACK)


# All that lights up, each part as far along as light gets to it.
static func _draw_line(m: Model) -> void:
	var ring := Surf.ring(RADIUS + 0.03, RADIUS - 0.03, 96)
	for i in ring.pos.size():
		ring.uv[i] = Vector2(RADIUS * (PI - absf(atan2(ring.pos[i].y, ring.pos[i].x))), 0)
	m.add(ring, Paint.POWER, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))
	var over := PI * RADIUS
	var strip := Surf.rect(_POST - RADIUS, 0.05)
	for i in strip.pos.size():
		strip.uv[i] = Vector2(over + strip.pos[i].x + (_POST - RADIUS) / 2, 0)
	m.add(strip, Paint.POWER, Transform3D(Surf.FLAT, Vector3((_POST + RADIUS) / 2, Paint.OFF, 0)))
	m.add(Machined.measured(_way(), 0.04, over + _POST - RADIUS), Paint.POWER)
	var core := Surf.cylinder(0.085, 0.4, 24)
	core.uv.fill(Vector2(_long() - 0.31, 0))
	m.put(core, Paint.POWER, Vector3(0, _LANTERN, 0))
