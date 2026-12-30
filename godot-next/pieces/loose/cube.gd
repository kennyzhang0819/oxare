@tool
class_name Cube
extends Prop
# A cube as big as the ball: slate, a ribbed octagon in a green light on every side, its top's plate white.

const SIZE := 1.0


func _build() -> void:
	Made.clear(self)
	dress(self, Vector3(0, SIZE / 2, 0))


# Its look and shape, its middle at `at`: a Gate hangs one too.
static func dress(body: RigidBody3D, at := Vector3.ZERO) -> void:
	var place := Transform3D(Basis.IDENTITY, at)
	Made.mesh(body, Model.shared("cube", _draw), place)
	Made.shape(body, Made.box(Vector3.ONE * SIZE, rounding(Vector3.ONE * SIZE)), place)


static func _draw(m: Model) -> void:
	var c := SIZE
	m.add(Surf.rounded_box(Vector3.ONE * c, rounding(Vector3.ONE * c), 3), Paint.CUBE_SIDE)
	for q: Vector2 in [Vector2(0, 0), Vector2(PI / 2, 0), Vector2(PI, 0), Vector2(-PI / 2, 0), Vector2(0, PI / 2), Vector2(0, -PI / 2)]:
		var b := Basis(Vector3.UP, q.x) * Basis(Vector3.RIGHT, q.y)
		if q.y < 0:
			m.add(Surf.rect(c * 0.8, c * 0.8), Paint.CUBE_TOP, Transform3D(b, b * Vector3(0, 0, c / 2 + Paint.OFF - Paint.LAYER)))
		m.add(Surf.frame(c * 0.9, c * 0.9, c * 0.05), Paint.TRIM, Transform3D(b, b * Vector3(0, 0, c / 2 + Paint.OFF)))
		m.add(Surf.frame(c * 0.8, c * 0.8, c * 0.02), Paint.LIGHT_LOOSE, Transform3D(b, b * Vector3(0, 0, c / 2 + Paint.OFF)))
