@tool
class_name Magnet
extends AnimatableBody3D
# A dark drum that pulls the ball toward its axis: full against it, fading to nothing at its reach, which glows on
# whatever it stands on.

const RADIUS := 1.0
const HEIGHT := 1.0
const REACH := 5.0
const FEEL: Feel = preload("res://ball/feel.tres")

@onready var _zone: Area3D = $Zone
@onready var _aura: Decal = $Aura


func _ready() -> void:
	add_to_group(&"styled")
	restyle()
	Made.mesh(self, Model.shared("magnet", _draw))
	var bands := _bands()
	var all := bands[0]
	for b in bands.slice(1):
		all.append_array(b.slice(1))
	Made.shape(self, Made.surface(Geo.revolve(all, 48)))
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(_delta: float) -> void:
	for ball: Ball in _zone.get_overlapping_bodies():
		ball.apply_central_force(_pull(ball.global_position))


# A decal can't read the palette, so it is told of a new style.
func restyle() -> void:
	if Style.worn:
		_aura.modulate = Color(Style.worn.danger, _aura.modulate.a)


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


# Its outline as [radius, y] in the bands it is painted in: foot, lower disc, groove, upper disc, glow, rim, sunk top.
static func _bands() -> Array[PackedVector2Array]:
	var r := RADIUS
	var h := HEIGHT
	var b := 0.03
	var rim := PackedVector2Array()
	for k in 9:
		var a := (PI / 2) * k / 8
		rim.push_back(Vector2(r - 0.18 + 0.18 * cos(a), 0.76 + (h - 0.76) * sin(a)))
	var top := r - 0.26
	rim.push_back(Vector2(top, h))
	return [
		PackedVector2Array([Vector2(r - b, 0), Vector2(r, b), Vector2(r, 0.1)]),
		PackedVector2Array([Vector2(r, 0.1), Vector2(r, 0.4), Vector2(r - b, 0.43)]),
		PackedVector2Array([Vector2(r - b, 0.43), Vector2(r - 0.1, 0.45), Vector2(r - 0.1, 0.49), Vector2(r - b, 0.51)]),
		PackedVector2Array([Vector2(r - b, 0.51), Vector2(r, 0.54), Vector2(r, 0.68)]),
		PackedVector2Array([Vector2(r, 0.68), Vector2(r, 0.76)]),
		rim,
		PackedVector2Array([Vector2(top, h), Vector2(top - b, h - b), Vector2(0, h - b)]),
	]


static func _draw(m: Model) -> void:
	var bands := _bands()
	var paints: Array[Material] = [Paint.LIGHT_DANGER, Paint.DANGER_DARK, Paint.DARK, Paint.DARK, Paint.LIGHT_DANGER, Paint.BODY, Paint.BOARD_ROUND]
	for i in bands.size():
		m.add(Surf.revolve(bands[i], 48, bands[-1][0].x), paints[i])
