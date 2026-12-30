@tool
class_name Barrier
extends AnimatableBody3D
# A rounded white pod on two legs with a cyan band along its bottom, a circuit board on each long face and a louvred
# grille on each end.

const WIDTH := 2.5
const HEIGHT := 1.4
const DEPTH := 0.5
const LEG := 0.16
const LEG_X := 0.4
const LEG_R := 0.12
const ROUND := 0.2


func _ready() -> void:
	Made.mesh(self, Model.shared("barrier", _draw))


static func _draw(m: Model) -> void:
	var h := HEIGHT - LEG
	m.put(Surf.rounded_box(Vector3(WIDTH, h, DEPTH), ROUND), Paint.WHITE, Vector3(0, LEG + h / 2, 0))
	for yaw: float in [0.0, PI]:
		var b := Basis(Vector3.UP, yaw)
		m.add(Surf.rect(WIDTH - 2 * ROUND, 0.1), Paint.GLOW_CYAN, Transform3D(b, b * Vector3(0, LEG + ROUND + 0.06, DEPTH / 2 + Paint.OFF)))
		m.add(Surf.rect(WIDTH * 0.6, h * 0.4), Paint.BOARD_WIDE, Transform3D(b, b * Vector3(0, LEG + h * 0.62, DEPTH / 2 + Paint.OFF)))
		b = Basis(Vector3.UP, yaw + PI / 2)
		m.add(Surf.rect(DEPTH - 2 * ROUND, h * 0.4), Paint.GRILLE, Transform3D(b, b * Vector3(0, LEG + h * 0.62, WIDTH / 2 + Paint.OFF)))
	for x: float in [LEG_X, -LEG_X]:
		m.put(Surf.cylinder(LEG_R, LEG + 0.1, 24), Paint.WHITE, Vector3(x, (LEG + 0.1) / 2, 0))
