@tool
class_name BalancePlate
extends Node3D
# A round plate balanced on the tip of a cone. It leans whichever way the ball goes, and comes level again without it. Its
# origin is on the plate, at its middle.

const _THICK := 0.24
const _CONE := 1.6

@export_range(1.5, 8, 0.5, "or_greater") var radius := 3.0:
	set(v):
		radius = maxf(v, 0.5)
		Made.again(self)
## Degrees it leans with the ball halfway out to its edge.
@export_range(2, 40, 1, "suffix:°") var lean := 12.0

@onready var plate: RigidBody3D = $Plate


func _ready() -> void:
	_build()
	set_physics_process(not Engine.is_editor_hint())
	if not Engine.is_editor_hint():
		plate.top_level = true


# Sprung back to level, and damped so it swings through no more than once.
func _physics_process(_delta: float) -> void:
	var hold := Ball.FEEL.gravity * (radius / 2) / sin(deg_to_rad(lean))
	var inertia := plate.mass * radius * radius / 4
	plate.apply_torque(plate.global_basis.y.cross(global_basis.y) * hold - plate.angular_velocity * 1.1 * sqrt(hold * inertia))


func _build() -> void:
	Made.clear(self)
	Made.clear(plate)
	plate.top_level = false
	plate.transform = Transform3D.IDENTITY
	Made.mesh(plate, Model.shared("balance plate %s" % radius, _draw))
	Made.shape(plate, Made.cylinder(radius, _THICK, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, -_THICK / 2, 0)))
	Made.mesh(self, Model.shared("balance cone", func(m: Model) -> void:
		m.add(Surf.revolve(PackedVector2Array([Vector2(0.55, -_THICK - _CONE), Vector2(0.06, -_THICK)]), 48), Paint.BLACK)
		m.put(Surf.disc(0.55, 48, false), Paint.BLACK, Vector3(0, -_THICK - _CONE, 0))
		m.put(Surf.cylinder(0.5, 0.03, 48), Paint.LIGHT, Vector3(0, -_THICK - _CONE - 0.015, 0))))


# A round grille in a thin rim.
func _draw(m: Model) -> void:
	m.put(Surf.band(radius, radius - 0.16, _THICK, 96), Paint.WHITE, Vector3(0, -_THICK / 2, 0))
	Machined.grille(m, radius - 0.16, 0.5, _THICK - 0.04)
