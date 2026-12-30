class_name Machined
# What the pieces have in common: plain metal, cut through by a black gap with a line of light in it, and white marks.

const _GAP := 0.09
const _DEEP := 0.05
const _LINE := 0.028


# A block standing at the origin, cut through level at `y`: iron under the cut, steel over it.
static func block(m: Model, size: Vector3, y: float, r := 0.1) -> void:
	var low := y - _GAP / 2
	var high := size.y - y - _GAP / 2
	m.put(Surf.rounded_box(Vector3(size.x, low, size.z), r), Paint.IRON, Vector3(0, low / 2, 0))
	m.put(Surf.rounded_box(Vector3(size.x, high, size.z), r), Paint.STEEL, Vector3(0, size.y - high / 2, 0))
	cut(m, Vector3(size.x, _GAP + 2 * r, size.z), Vector3(0, y, 0))


# The inside of a cut through something `size` across, seen in the gap: black, with the line of light round it.
static func cut(m: Model, size: Vector3, at: Vector3) -> void:
	m.put(Surf.box(size - Vector3(2 * _DEEP, 0, 2 * _DEEP)), Paint.BLACK, at)
	m.put(Surf.box(Vector3(size.x - 2 * _DEEP + 0.03, _LINE, size.z - 2 * _DEEP + 0.03)), Paint.LIGHT, at)


# The same round a drum of radius `r`.
static func round_cut(m: Model, r: float, high: float, at: Vector3) -> void:
	m.put(Surf.tube_side(r - _DEEP, high, 48), Paint.BLACK, at)
	m.put(Surf.cylinder(r - _DEEP + 0.015, _LINE, 48), Paint.LIGHT, at)


# A channel `w` x `h` let into a face lying in the x-y plane of `at`, with a line of light down its longer way.
static func channel(m: Model, w: float, h: float, at: Transform3D) -> void:
	m.add(Surf.patch(Poly.round_rect(w, h, minf(w, h) / 2)), Paint.BLACK, at)
	var line := Vector2(_LINE, h - w) if h > w else Vector2(w - h, _LINE)
	m.add(Surf.patch(Poly.round_rect(line.x, line.y, _LINE / 2, Vector2.ZERO, 3)), Paint.LIGHT, at.translated_local(Vector3(0, 0, Paint.LAYER)))


# White brackets in the corners of a w x h face lying in the x-y plane of `at`: this can be shoved.
static func brackets(m: Model, w: float, h: float, at: Transform3D, reach := 0.42, thick := 0.09, inset := 0.1) -> void:
	reach = minf(reach, minf(w, h) * 0.3)
	var l := PackedVector2Array([Vector2(0, 0), Vector2(reach, 0), Vector2(reach, -thick), Vector2(thick, -thick), Vector2(thick, -reach), Vector2(0, -reach)])
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			for v in l:
				pts.push_back(Vector2(x * (w / 2 - inset - v.x), y * (h / 2 - inset + v.y)))
			m.add(Surf.patch(pts), Paint.WHITE, at)


# < > in the x-y plane of `at`, their tips `tip` out from the middle: this slides that way.
static func sideways(m: Model, at: Transform3D, tip: float, w := 0.34, thick := 0.07) -> void:
	for dir: float in [-1.0, 1.0]:
		m.add(Surf.arrow(w, thick, 1.0), Paint.WHITE, at * Transform3D(Basis(Vector3.BACK, -dir * PI / 2), Vector3(dir * tip, 0, 0)))
