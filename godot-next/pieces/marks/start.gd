@tool
class_name Start
extends AnimatableBody3D
# The pad the ball starts on, a shallow bowl of rings. Turn it to choose which way the player first looks (-z).

const RADIUS := 1.03
const HEIGHT := 0.22
const _BOWL := 0.75
const _DIP := 0.16
const _EDGE := 0.12
const _EDGE_STEPS := 6
# The ball's middle, at rest in the bowl.
const REST := HEIGHT - _DIP + Ball.RADIUS


func _ready() -> void:
	Made.mesh(self, Model.shared("start", _draw))
	Made.shape(self, Made.surface(Geo.revolve(_outline(), 48)))


# Its outline as [radius, y], outside in: the side rounding onto the rim, the rim, then the bowl down to the middle.
static func _outline() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(RADIUS, 0)])
	for k in _EDGE_STEPS + 1:
		var t := (float(k) / _EDGE_STEPS) * (PI / 2)
		out.push_back(Vector2(RADIUS - _EDGE + _EDGE * cos(t), HEIGHT - _EDGE + _EDGE * sin(t)))
	out.push_back(Vector2(_BOWL, HEIGHT))
	var rho := (_BOWL * _BOWL + _DIP * _DIP) / (2 * _DIP)
	for k in 10:
		var r := _BOWL * (1 - (k + 1) / 10.0)
		out.push_back(Vector2(r, HEIGHT - _DIP + (rho - sqrt(rho * rho - r * r))))
	return out


static func _draw(m: Model) -> void:
	var line := _outline()
	var rim := _EDGE_STEPS + 1
	m.add(Surf.revolve(line.slice(0, rim + 1), 48), Paint.WHITE)
	m.add(Surf.revolve(line.slice(rim, rim + 2), 48, RADIUS), Paint.START_RIM)
	m.add(Surf.revolve(line.slice(rim + 1), 48, _BOWL), Paint.START_BOWL)


# Where the ball is set down: just over its resting place, facing the way the pad does.
func ball_place() -> Transform3D:
	return global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, REST + 0.3, 0))
