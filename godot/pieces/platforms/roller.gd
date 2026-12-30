@tool
class_name Roller
extends AnimatableBody3D
# A drum of steel staves lying along z that turns under the ball and carries it off sideways, so it has to be steered against. Its
# origin is on the top of it, at its middle.

@export_range(2, 40, 0.5, "or_greater") var length := 8.0:
	set(v):
		length = v
		Made.again(self)
@export_range(0.5, 5, 0.1, "or_greater") var radius := 1.4:
	set(v):
		radius = v
		Made.again(self)
## How fast its surface runs, in units a second: to the right if positive.
@export_range(-6, 6, 0.1, "or_greater", "or_less") var speed := 1.5

@onready var _drum: AnimatableBody3D = $Drum


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(delta: float) -> void:
	_drum.rotate_z(-speed / radius * delta)


func _build() -> void:
	Made.clear(self)
	Made.clear(_drum)
	_drum.position = Vector3(0, -radius, 0)
	var lying := Transform3D(Basis(Vector3.RIGHT, PI / 2))
	Made.mesh(_drum, Model.shared("roller %s %s" % [length, radius], _draw), lying)
	Made.shape(_drum, Made.cylinder(radius, length, 0.04), lying)
	Made.mesh(self, Model.shared("roller axle %s %s" % [length, radius], _draw_axle), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -radius, 0)))


# The gaps between its staves show it turning.
func _draw(m: Model) -> void:
	var n := maxi(8, roundi(TAU * radius / 0.55))
	var gap := 0.07 / radius
	var turn := TAU / n
	for k in n:
		var a := k * turn
		var stave := Surf.tube_side(radius, length, 4, a + gap / 2, turn - gap)
		for side: float in [a + gap / 2, a + turn - gap / 2]:
			var out := Vector3(sin(side), 0, cos(side))
			var face := Surf.rect(0.08, length)
			m.add(face if side > a + turn / 2 else face.turned(), Paint.WHITE, Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), out * (radius - 0.04)))
		m.add(stave, Paint.WHITE)
	m.add(Surf.tube_side(radius - 0.07, length - 0.04, 64), Paint.BLACK)
	for s: float in [-1.0, 1.0]:
		m.put(Surf.band(radius - 0.004, radius * 0.8, 0.05, 64), Paint.WHITE, Vector3(0, s * (length / 2 - 0.02), 0))
		m.put(Surf.disc(radius * 0.82, 64, s > 0), Paint.BLACK, Vector3(0, s * (length / 2 - 0.02), 0))
		m.put(Surf.band(radius * 0.34, radius * 0.31, 0.05, 48), Paint.LIGHT, Vector3(0, s * (length / 2 - 0.02), 0))
		for k in 3:
			var a := k * TAU / 3
			m.add(Surf.rounded_box(Vector3(radius * 0.86, 0.05, 0.1), 0.02, 1), Paint.WHITE, Transform3D(Basis(Vector3.UP, a), Vector3(0, s * (length / 2 - 0.02), 0) + Basis(Vector3.UP, a) * Vector3(radius * 0.43, 0, 0)))


func _draw_axle(m: Model) -> void:
	m.add(Surf.cylinder(radius * 0.22, length + 0.7, 24), Paint.BLACK)
