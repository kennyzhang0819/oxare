@tool
class_name Far
extends Node3D
# What stands far off on the plane of a room, half gone in the haze: arches, columns and one great ring. Nothing here is
# solid, or near enough to be reached for.

const _NEAREST := 58.0
const _FARTHEST := 190.0
const _RING := 46.0


func _ready() -> void:
	Made.clear(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var arch := Model.shared("far arch", _draw_arch)
	var column := Model.shared("far column", _draw_column)
	for k in 22:
		# Not where the great ring is.
		var a := lerpf(0.42, TAU - 0.42, (k + rng.randf_range(0.1, 0.9)) / 22)
		var far := lerpf(_NEAREST, _FARTHEST, rng.randf())
		var big := rng.randf_range(0.8, 2.4) * lerpf(1, 1.8, inverse_lerp(_NEAREST, _FARTHEST, far))
		var at := Transform3D(Basis(Vector3.UP, a + rng.randf_range(-0.5, 0.5)) * Basis.from_scale(Vector3.ONE * big), Vector3(-sin(a) * far, 0, -cos(a) * far))
		Made.mesh(self, arch if rng.randf() < 0.45 else column, at, false)
	Made.mesh(self, Model.shared("far ring", func(m: Model) -> void:
		m.add(Machined.hoop(_RING, 1.5, 128), Paint.STONE, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))), Transform3D(Basis(Vector3.UP, 0.22), Vector3(-26, 20, -235)), false)


# Two legs and a half round over them.
static func _draw_arch(m: Model) -> void:
	for x: float in [-3.0, 3.0]:
		m.put(Surf.rounded_box(Vector3(1.1, 7, 1.1), 0.05, 1), Paint.STONE, Vector3(x, 3.5, 0))
		m.put(Surf.rounded_box(Vector3(1.45, 0.35, 1.45), 0.05, 1), Paint.STONE, Vector3(x, 7, 0))
	var bow := PackedVector2Array()
	for k in 25:
		bow.push_back(Vector2.from_angle(PI * k / 24) * 3.55)
	for k in 25:
		bow.push_back(Vector2.from_angle(PI - PI * k / 24) * 2.45)
	m.add(Surf.bar(bow, 1.0, 0.04, 1), Paint.STONE, Transform3D(Basis.IDENTITY, Vector3(0, 7.15, 0)))


static func _draw_column(m: Model) -> void:
	m.put(Surf.rounded_box(Vector3(1.7, 0.5, 1.7), 0.06, 1), Paint.STONE, Vector3(0, 0.25, 0))
	m.add(Surf.cylinder(0.55, 11, 20), Paint.STONE, Transform3D(Basis.IDENTITY, Vector3(0, 6, 0)))
	m.put(Surf.rounded_box(Vector3(1.7, 0.5, 1.7), 0.06, 1), Paint.STONE, Vector3(0, 11.7, 0))
