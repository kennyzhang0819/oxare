class_name Orbit
extends Camera3D
# The editor's camera, circling a point: right-drag turns it, middle-drag slides it, the wheel or a trackpad zooms,
# and WASD moves along the ground.

var target: Vector3
var yaw: float
var pitch: float
var distance: float


func _init(eye: Vector3, at: Vector3) -> void:
	fov = 50
	near = 0.1
	far = 1200
	target = at
	var d := eye - at
	distance = d.length()
	yaw = atan2(d.x, d.z)
	pitch = asin(d.y / distance)
	_place()


func _place() -> void:
	basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	position = target + basis.z * distance


func turn(by: Vector2) -> void:
	var k := TAU / get_viewport().get_visible_rect().size.y
	yaw -= by.x * k
	pitch = clampf(pitch + by.y * k, -PI / 2 + 1e-3, PI / 2 - 1e-3)
	_place()


func slide(by: Vector2) -> void:
	var k := 2 * distance * tan(deg_to_rad(fov / 2)) / get_viewport().get_visible_rect().size.y
	target += (basis.y * by.y - basis.x * by.x) * k
	_place()


func zoom(factor: float) -> void:
	distance = clampf(distance * factor, 0.5, 900)
	_place()


# Along the ground, `way` right and forward, faster the further out it is.
func walk(way: Vector2, delta: float) -> void:
	target += Basis(Vector3.UP, yaw) * Vector3(way.x, 0, -way.y).normalized() * distance * 0.9 * delta
	_place()


# Where a point of the window looks to, as [from, direction].
func ray(at: Vector2) -> Array[Vector3]:
	return [project_ray_origin(at), project_ray_normal(at)]


# Where the window point `at` meets the level plane at height `y`, or null.
func on_level(at: Vector2, y: float) -> Variant:
	return Plane(Vector3.UP, y).intersects_ray(project_ray_origin(at), project_ray_normal(at))
