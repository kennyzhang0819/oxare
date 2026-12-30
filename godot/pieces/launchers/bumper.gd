@tool
class_name Bumper
extends AnimatableBody3D
# A steel drum with a striped rubber band that throws the ball straight back off its side.

const RADIUS := 1.0
const HEIGHT := 1.0
const FEEL: Feel = preload("res://ball/feel.tres")

@onready var _sparks: GPUParticles3D = $Sparks


func _ready() -> void:
	Made.mesh(self, Model.shared("bumper", _draw))
	var bands := _bands()
	var all := bands[0]
	for b in bands.slice(1):
		all.append_array(b.slice(1))
	Made.shape(self, Made.surface(Geo.revolve(all, 48)))


# Its outline as [radius, y] in the four bands it is painted in: base, rubber, rim, flat top.
static func _bands() -> Array[PackedVector2Array]:
	var inner := RADIUS - 0.08
	var rubber := PackedVector2Array()
	for k in 11:
		var a := -PI / 2 + PI * k / 10
		rubber.push_back(Vector2(inner + (RADIUS - inner) * cos(a), 0.43 + 0.19 * sin(a)))
	var rim := PackedVector2Array()
	for k in 9:
		var a := (PI / 2) * k / 8
		rim.push_back(Vector2(inner - 0.16 + 0.16 * cos(a), 0.62 + (HEIGHT - 0.62) * sin(a)))
	return [PackedVector2Array([Vector2(inner - 0.02, 0), Vector2(inner, 0.24)]), rubber, rim, PackedVector2Array([rim[-1], Vector2(0, HEIGHT)])]


static func _draw(m: Model) -> void:
	var bands := _bands()
	var paints: Array[Material] = [Paint.BLACK, Paint.STRIPES_ROUND, Paint.STEEL, Paint.STEEL]
	for i in bands.size():
		m.add(Surf.revolve(bands[i], 48), paints[i])
	m.add(Surf.ring(0.52, 0.47), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, HEIGHT + Paint.OFF, 0)))


func struck_by(ball: Ball) -> void:
	var at := global_transform.affine_inverse() * ball.global_position
	if at.y < 0 or at.y > HEIGHT:
		return
	var out := (global_basis * Vector3(at.x, 0, at.z)).normalized()
	if ball.throw(out, Vector3.ZERO, FEEL.bumper_bounce, FEEL.bumper_kick):
		_sparks.global_transform = Transform3D(Basis.looking_at(out, global_basis.y), global_position + out * RADIUS + global_basis.y * 0.43)
		_sparks.restart()
