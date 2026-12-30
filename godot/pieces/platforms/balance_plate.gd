@tool
class_name BalancePlate
extends AnimatableBody3D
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


# Two thin plates with light between, the top one cut by fine black rings about its middle.
func _draw(m: Model) -> void:
	m.add(Surf.drum(radius, -0.1, 0, 0.04, 96), Paint.WHITE)
	m.add(Surf.drum(radius * 0.7, -_THICK, -_THICK + 0.08, 0.03, 96), Paint.WHITE)
	m.add(Surf.tube_side(radius * 0.66, _THICK - 0.18, 96), Paint.LIGHT, Transform3D(Basis.IDENTITY, Vector3(0, -(0.1 + _THICK - 0.08) / 2, 0)))
	var top := Surf.disc(radius - 0.12, 96)
	for i in top.pos.size():
		top.uv[i] = Vector2(top.pos[i].x, top.pos[i].z)
	m.put(top, Paint.DECK_GREY, Vector3(0, Paint.LAYER, 0))
	for k in range(1, 4):
		var r := radius * k / 4
		m.add(Surf.ring(r + 0.02, r - 0.02, 96), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))
