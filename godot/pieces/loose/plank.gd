@tool
class_name Plank
extends AnimatableBody3D
# A tall panel hinged along its foot, for the ball to knock over: standing on the surface it is a wall that falls into a
# bridge. Its origin is on the surface, with the panel across x.

const THICKNESS := 0.12
const _HINGE_Y := THICKNESS / 2 + 0.01
const _BARREL := 0.35
const _MOUNT_ROUND := 0.05
# Where a wall-mounted one's hinge is, down over the platform's lip and out from its side.
const _SIDE_HINGE := Vector3(0, -(Platform.LIP_DROP + THICKNESS / 2), -(THICKNESS / 2 + 0.04))

## Width and height of the panel.
@export var size := Vector2(4, 8):
	set(v):
		size = v.max(Vector2.ONE * 0.5)
		Made.again(self)
## Degrees it starts leaning over, toward -z.
@export_range(-90, 180, 1, "suffix:°") var tilt := 0.0:
	set(v):
		tilt = v
		Made.again(self)
## Hung on brackets on a platform's side wall instead of standing on its top. Its origin is on the edge, with -z out over
## the drop.
@export var on_wall := false:
	set(v):
		on_wall = v
		Made.again(self)
## How high up its posts the hinge is.
@export_range(0, 10, 0.5, "or_greater") var raised := 0.0:
	set(v):
		raised = v
		Made.again(self)
## Stays put, however it leans, until something touches the panel.
@export var waits := false

@onready var panel: RigidBody3D = $Panel
@onready var _joint: HingeJoint3D = $Hinge


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	if waits:
		panel.freeze = true
		panel.body_shape_entered.connect(_on_touched)
	else:
		panel.top_level = true
	_joint.node_a = ^".."
	_joint.node_b = ^"../Panel"


# The panel is its first shape; a touch of the hinge doesn't count.
func _on_touched(_rid: RID, _body: Node, _shape: int, own_shape: int) -> void:
	if own_shape == 0 and panel.freeze:
		_let_go.call_deferred()


func _let_go() -> void:
	panel.top_level = true
	panel.freeze = false


func _hinge() -> Vector3:
	return _SIDE_HINGE if on_wall else Vector3(0, _HINGE_Y + raised, 0)


# The fixed mounts the hinge turns in, each a place and a size.
func _mounts() -> Array[AABB]:
	var y := _hinge().y
	var out: Array[AABB] = []
	for side: float in [1.0, -1.0]:
		var box := AABB(Vector3.ZERO, Vector3(0.6, 0.42, 0.34) if on_wall else Vector3(0.5, y + 0.12, 0.34))
		var at := Vector3(side * (size.x / 2 + 0.05 + box.size.x / 2), y - 0.06 if on_wall else box.size.y / 2, -0.09 if on_wall else 0.0)
		box.position = at - box.size / 2
		out.append(box)
	return out


func _build() -> void:
	Made.clear(self)
	Made.clear(panel)
	Made.mesh(self, Model.shared("plank mounts %s %s %s" % [size.x, on_wall, raised], _draw_mounts))
	for m in _mounts():
		Made.shape(self, Made.box(m.size, _MOUNT_ROUND), Transform3D(Basis.IDENTITY, m.get_center()))
	var lean := Basis(Vector3.RIGHT, -deg_to_rad(clampf(tilt, 0, 180) if on_wall else clampf(tilt, -90, 90)))
	panel.top_level = false
	panel.transform = Transform3D(lean, _hinge() + lean.y * size.y / 2)
	_joint.position = _hinge()
	var r := THICKNESS / 2 - 0.01
	Made.mesh(panel, Model.shared("plank %s" % size, _draw_panel))
	Made.shape(panel, Made.box(Vector3(size.x, size.y, THICKNESS), r))
	Made.shape(panel, Made.cylinder(THICKNESS / 2, size.x + 2 * _BARREL), Transform3D(Surf.ALONG_X, Vector3(0, -size.y / 2, 0)))


# A tall tiled panel with a green rim on both faces, on a barrel through its base.
func _draw_panel(m: Model) -> void:
	board(m, Vector3(size.x, size.y, THICKNESS), 0.15, Basis.IDENTITY)
	m.add(Surf.cylinder(THICKNESS / 2, size.x + 2 * _BARREL, 16), Paint.BODY, Transform3D(Surf.ALONG_X, Vector3(0, -size.y / 2, 0)))


# A tiled board standing up in x and y, `turn`ed as it lies, with a green rim `edge` in on both faces.
static func board(m: Model, size_of: Vector3, edge: float, turn: Basis) -> void:
	m.add(Surf.rounded_box((turn * size_of).abs(), size_of.z / 2 - 0.01, 4, 1), Paint.DECK_LOOSE)
	for yaw: float in [0.0, PI]:
		var b := turn * Basis(Vector3.UP, yaw)
		m.add(Surf.frame(size_of.x - 2 * edge, size_of.y - 2 * edge, 0.1), Paint.LIGHT_LOOSE, Transform3D(b, b * Vector3(0, 0, size_of.z / 2 + Paint.OFF)))


# A lit yoke at each side, or a bracket on the wall: a green band runs round it near its top, and its foot if it is tall.
func _draw_mounts(m: Model) -> void:
	for box in _mounts():
		var half := box.size.y / 2
		m.put(Surf.rounded_box(box.size, _MOUNT_ROUND, 2), Paint.BODY, box.get_center())
		for y: float in ([half - 0.08, 0.08 - half] if on_wall or raised > 0 else [half - 0.06]):
			m.put(Surf.box(Vector3(box.size.x + 0.008, 0.04, box.size.z + 0.008)), Paint.LIGHT_LOOSE, box.get_center() + Vector3(0, y, 0))
