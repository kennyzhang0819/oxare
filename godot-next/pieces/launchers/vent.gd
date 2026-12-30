class_name Vent
# Markings launchers and sliders share.

# A dark plate w x d with well rounded corners, lying level, striped across in light bands kept inside its corners.
static func draw(m: Model, w: float, d: float) -> void:
	var r := rounding(w, d)
	m.add(Surf.patch(Poly.round_rect(w, d, r)), Paint.METAL, Transform3D(Surf.FLAT, Vector3(0, Paint.LAYER, 0)))
	var sl := d - 0.1
	var n := maxi(3, roundi(sl / 0.22))
	var pitch := sl / n
	for k in n:
		var z := -sl / 2 + (k + 0.5) * pitch
		var length := w - 0.1 - 2 * corner_at(d / 2 - absf(z) - pitch / 4, r)
		if length >= 0.05:
			m.add(Surf.rect(length, pitch / 2), Paint.TRIM, Transform3D(Surf.FLAT, Vector3(0, 2 * Paint.LAYER, z)))


static func rounding(w: float, d: float) -> float:
	return minf(0.35, 0.3 * minf(w, d))


# How far a corner of radius `r` eats into a stripe `end` short of the plate's edge.
static func corner_at(end: float, r: float) -> float:
	return r - sqrt(maxf(0, r * r - (r - end) * (r - end))) if end < r else 0.0


# < > in the x-y plane of `at`, their tips `tip` out from the middle and their arms reaching `arm` back.
static func chevrons(m: Model, at: Transform3D, tip: float, arm: float, thick: float, over: float) -> void:
	for dir: float in [-1.0, 1.0]:
		for up: float in [1.0, -1.0]:
			m.add(Surf.rect(arm * sqrt(2.0) + over, thick), Paint.LIGHT_LOOSE, at * Transform3D(Basis(Vector3.BACK, -dir * up * PI / 4), Vector3(dir * (tip - arm / 2), up * arm / 2, 0)))
