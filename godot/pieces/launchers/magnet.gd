@tool
class_name Magnet
extends AnimatableBody3D
# A magnet's field in steel: thin bars leaping from a white pole round to a black one, about a core of light. It pulls the
# ball toward its axis: full against it, fading to nothing at its reach, which glows on whatever it stands on.

const RADIUS := 1.0
const HEIGHT := 1.0
const REACH := 5.0
const _HEAD := 0.45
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
	m.add(Surf.drum(0.36, 0, 0.12, 0.03), Paint.BLACK)
	m.add(Surf.drum(0.36, HEIGHT - 0.12, HEIGHT, 0.03), Paint.WHITE)
	m.add(Machined.rod_between(Vector3(0, 0.12, 0), Vector3(0, HEIGHT - 0.12, 0), 0.06, 20), Paint.LIGHT)
	var line := PackedVector3Array()
	for k in 25:
		var a := lerpf(-1.0, 1.0, k / 24.0) * deg_to_rad(118)
		line.push_back(Vector3(0.5 + (RADIUS - 0.5 - Machined.ROD) * cos(a), HEIGHT / 2 + (HEIGHT / 2 - Machined.ROD) * sin(a), 0))
	var arc := Machined.bent(line, Machined.ROD)
	for k in 16:
		m.add(arc, Paint.WHITE, Transform3D(Basis(Vector3.UP, k * TAU / 16)))
