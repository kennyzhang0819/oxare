@tool
class_name Start
extends AnimatableBody3D
# Where a level starts: a small star on the floor, or for the older levels a pad the ball rests in, a steel ring with a line
# of light in it round a shallow iron bowl. Turn it to choose which
# way the player first looks (-z).

const RADIUS := 1.03
const HEIGHT := 0.22
const _BOWL := 0.75
const _DIP := 0.16
const _EDGE := 0.12
const _EDGE_STEPS := 6
# How far the points of the star on the floor reach.
const _STAR := 0.45
# The ball's middle, at rest in the bowl.
const REST := HEIGHT - _DIP + Ball.RADIUS

## Only a small star on the floor, with nothing to roll over, instead of a bowl.
@export var flush := false:
	set(v):
		flush = v
		Made.again(self)


func _ready() -> void:
	_build()


func _build() -> void:
	Made.clear(self)
	if flush:
		Made.mesh(self, Model.shared("start star", _draw_star))
		# Godot warns about a body without a shape.
		Made.shape(self, Made.box(Vector3(1, 0.01, 1))).disabled = true
		return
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


static func _draw_star(m: Model) -> void:
	var shape := PackedVector2Array()
	for k in 8:
		shape.push_back(Vector2.from_angle(PI / 2 - k * TAU / 8) * (0.09 if k % 2 else _STAR))
	m.add(Surf.patch(shape), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))


static func _draw(m: Model) -> void:
	var line := _outline()
	var rim := _EDGE_STEPS + 1
	m.add(Surf.revolve(line.slice(0, rim + 2), 64), Paint.WHITE)
	m.add(Surf.ring(0.85, 0.81, 64), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, HEIGHT + Paint.OFF, 0)))
	var bowl := line.slice(rim + 1)
	m.add(Surf.revolve(bowl, 64), Paint.IRON)
	# Two fine black rings cut round the bowl.
	for k: int in [3, 6]:
		var out := (bowl[k - 1] - bowl[k + 1]).orthogonal().normalized()
		out *= signf(out.y) * Paint.OFF
		m.add(Surf.revolve(PackedVector2Array([bowl[k].lerp(bowl[k - 1], 0.18) + out, bowl[k].lerp(bowl[k + 1], 0.18) + out]), 64), Paint.BLACK)


# Where the ball is set down: just over its resting place, facing the way the pad does.
func ball_place() -> Transform3D:
	return global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, (Ball.RADIUS if flush else REST) + 0.3, 0))
