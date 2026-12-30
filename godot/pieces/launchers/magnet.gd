@tool
class_name Magnet
extends AnimatableBody3D
# A drum split in two poles, one light and one dark, with light in the split and hoops of wire leaping from one to the
# other. It pulls the ball toward its axis: full against it, fading to nothing at its reach, which glows on whatever it
# stands on.

const RADIUS := 1.0
const HEIGHT := 1.0
const REACH := 5.0
const _HEAD := 0.1
const FEEL: Feel = preload("res://ball/feel.tres")

@onready var _zone: Area3D = $Zone


func _ready() -> void:
	Made.mesh(self, Model.shared("magnet", _draw))
	Made.shape(self, Made.surface(Geo.revolve(_outline(), 48)))
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(_delta: float) -> void:
	for ball: Ball in _zone.get_overlapping_bodies():
		ball.apply_central_force(_pull(ball.global_position))


# The level part is held under the throttle, so the ball can always be driven off.
func _pull(at: Vector3) -> Vector3:
	var l := global_transform.affine_inverse() * at
	var d := Vector2(l.x, l.z).length()
	if d < 1e-6 or d >= REACH or l.y < -Ball.RADIUS or l.y > HEIGHT + 2 * Ball.RADIUS:
		return Vector3.ZERO
	var near := minf(1, (REACH - d) / (REACH - RADIUS - Ball.RADIUS))
	var pull := global_basis * Vector3(-l.x, 0, -l.z) * (FEEL.magnet_force * pow(near, FEEL.magnet_falloff) / d)
	var across := Vector2(pull.x, pull.z).length()
	var most := FEEL.magnet_hold * FEEL.throttle_force
	return pull * Vector3(most / across, 1, most / across) if across > most else pull


# Its outline as [radius, y], from its foot over its rounded head to the middle.
static func _outline() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(RADIUS, 0)])
	for k in 9:
		var a := (PI / 2) * k / 8
		out.push_back(Vector2(RADIUS - _HEAD + _HEAD * cos(a), HEIGHT - _HEAD + _HEAD * sin(a)))
	out.push_back(Vector2(0, HEIGHT))
	return out


static func _draw(m: Model) -> void:
	var gap := 0.045
	var bevel := 0.04
	var half := PackedVector2Array()
	for k in 41:
		var v := Vector2.from_angle(lerpf(-PI / 2, PI / 2, k / 40.0)) * (RADIUS - bevel)
		half.push_back(Vector2(maxf(v.x, gap + bevel), v.y))
	for side in 2:
		m.add(Surf.bar(half, HEIGHT - 2 * bevel, bevel, 2), Paint.IRON if side else Paint.WHITE, Transform3D(Basis(Vector3.UP, side * PI) * Surf.FLAT, Vector3(0, HEIGHT / 2, 0)))
	m.put(Surf.box(Vector3(0.03, HEIGHT - 0.1, 2 * RADIUS - 0.26)), Paint.LIGHT, Vector3(0, HEIGHT / 2 - 0.02, 0))
	for r: float in [0.26, 0.45, 0.64]:
		var hoop: Array[Geo.Ring] = []
		for k in 25:
			var a := PI * k / 24
			hoop.append(Geo.Ring.new(Vector3(-cos(a) * r, HEIGHT - 0.01 + sin(a) * r, 0), Vector3(sin(a), cos(a), 0)))
		m.add(Surf.smooth(Geo.sweep_tube(hoop, 0.018, false, 8)), Paint.WHITE)
