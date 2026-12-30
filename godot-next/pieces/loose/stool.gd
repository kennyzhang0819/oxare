@tool
class_name Stool
extends SlidingPiece
# A white block with a green ring round its base and a circuit board inset in its top. The two faces it is pushed on carry
# a tall screen with ^ v chevrons; the two it slides past carry one with < > chevrons between two dark slots.

@export var size := Vector3(2, 1.2, 1):
	set(v):
		size = v.max(Vector3.ONE * 0.2)
		Made.again(self)


func _block_size() -> Vector3:
	return size


func _lift() -> float:
	return size.y / 2 + 0.02


func _dress(body: RigidBody3D) -> void:
	Made.mesh(body, Model.shared("stool %s" % size, _draw))
	Made.shape(body, Made.box(size, Prop.rounding(size)))


func _draw(m: Model) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var r := Prop.rounding(size)
	var off := Paint.OFF
	m.add(Surf.rounded_box(size, r, 3), Paint.WHITE)
	m.add(Surf.rect(w - 0.2, d - 0.2), Paint.BOARD_SHORT, Transform3D(Surf.FLAT, Vector3(0, h / 2 + off, 0)))
	for q: Array in [[PI / 2, w, d, true], [-PI / 2, w, d, true], [0.0, d, w, false], [PI, d, w, false]]:
		var b := Basis(Vector3.UP, q[0])
		var out: float = q[1] / 2
		var fw: float = q[2]
		m.add(Surf.rect(fw - 2 * r, 0.1), Paint.GLOW_GREEN, Transform3D(b, b * Vector3(0, -h / 2 + r + 0.06, out + off)))
		var face := func(x: float, z: float) -> Transform3D: return Transform3D(b, b * Vector3(x, h * 0.06, out + z))
		if q[3]:
			var ew := minf(fw * 0.5, 0.6)
			var eh := minf(h * 0.6, 0.8)
			m.add(Surf.patch(Poly.round_rect(ew, eh, 0.04)), Paint.SLATE, face.call(0.0, 0.002))
			_marks(m, face.call(0.0, off) * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), eh * 0.3)
		else:
			var sw := minf(fw * 0.36, 0.9)
			var sh := minf(h * 0.4, 0.6)
			m.add(Surf.patch(Poly.round_rect(sw, sh, 0.04)), Paint.SLATE, face.call(0.0, 0.002))
			_marks(m, face.call(0.0, off), sw * 0.36)
			for x: float in [sw / 2 + 0.16, -(sw / 2 + 0.16)]:
				m.add(Surf.patch(Poly.round_rect(0.12, sh * 0.85, 0.03)), Paint.METAL, face.call(x, 0.002))
				m.add(Surf.rect(0.04, sh * 0.5), Paint.SLATE, face.call(x, off))


# Sized from the tips' distance, so a pair always keeps a clear gap and never reads as a diamond.
static func _marks(m: Model, at: Transform3D, tip: float) -> void:
	var a := minf(0.13, tip * 0.4)
	var t := minf(0.045, a * 0.4)
	Vent.chevrons(m, at, tip, a, t, t * 0.7)
