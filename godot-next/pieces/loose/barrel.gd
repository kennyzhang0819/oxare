@tool
class_name Barrel
extends Prop
# A white rounded drum with a green ring near its foot and its head, and four circuit boards round its side.

@export_range(0.2, 5, 0.05, "or_greater") var radius := 0.4:
	set(v):
		radius = v
		Made.again(self)
@export_range(0.4, 10, 0.1, "or_greater") var height := 1.4:
	set(v):
		height = v
		Made.again(self)


func _build() -> void:
	Made.clear(self)
	var at := Transform3D(Basis.IDENTITY, Vector3(0, height / 2, 0))
	Made.mesh(self, Model.shared("barrel %s %s" % [radius, height], _draw), at)
	Made.shape(self, Made.cylinder(radius, height, _round()), at)


func _round() -> float:
	return rounding(Vector3(2 * radius, height, 2 * radius))


func _draw(m: Model) -> void:
	var rr := _round()
	var h := height
	var prof := PackedVector2Array()
	for s: float in [-1.0, 1.0]:
		for k in 7:
			var a := (PI / 2) * (k / 6.0 - (1 if s < 0 else 0))
			prof.push_back(Vector2(radius - rr + rr * cos(a), s * (h / 2 - rr) + rr * sin(a)))
	m.add(Surf.revolve(prof, 48), Paint.WHITE)
	for up: bool in [true, false]:
		m.put(Surf.disc(radius - rr, 48, up), Paint.WHITE, Vector3(0, h / 2 if up else -h / 2, 0))
	for s: float in [-1.0, 1.0]:
		m.put(Surf.tube_side(radius + Paint.OFF, 0.08, 48), Paint.GLOW_GREEN, Vector3(0, s * (h / 2 - rr - 0.08), 0))
	var ph := h - 2 * rr - 0.42
	var arc := minf(1.1, 0.5 / radius)
	if ph <= 0.1:
		return
	for k in 4:
		var a := (k + 0.5) * PI / 2
		m.add(Surf.tube_side(radius + Paint.OFF / 2, ph + 0.08, 12, a - arc / 2 - 0.06, arc + 0.12), Paint.METAL)
		m.add(Surf.tube_side(radius + Paint.OFF, ph, 12, a - arc / 2, arc), Paint.BOARD_TALL)
