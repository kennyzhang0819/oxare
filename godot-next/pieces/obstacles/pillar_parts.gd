class_name PillarParts
# The square pillar a Support and a Gate's legs are made of, stood up about its own axis with x across it: its trim, and
# the ears out of its sides.

const WIDTH := 0.8
const DEPTH := 0.7
const BEVEL := 0.07
const EAR_OUT := 0.22
const EAR_DEPTH := 0.48
const EAR_ROUND := 0.05


# The stretches of its stem between its collars, each (middle, panel height).
static func stretches(foot: float, top: float) -> PackedVector2Array:
	var z0 := foot + 0.45
	var z1 := top - 0.6
	var n := maxi(1, roundi((z1 - z0) / 2.6))
	var seg := (z1 - z0) / n
	var out := PackedVector2Array()
	for k in n:
		var h := minf(seg * 0.72, 2)
		if h >= 0.4:
			out.push_back(Vector2(z0 + (k + 0.5) * seg, h))
	return out


# One ear's corners on the `side` (+1 or -1) of x, to be rounded by EAR_ROUND.
static func ear(stretch: Vector2, side: float) -> PackedVector3Array:
	var r := EAR_ROUND
	var h := stretch.y * 0.34
	var xi := WIDTH / 2 - 0.15
	var xo := WIDTH / 2 + EAR_OUT - r
	var z := EAR_DEPTH / 2 - r
	var out := PackedVector3Array()
	for q: Vector2 in [Vector2(xi, -h - 0.11 + r), Vector2(xo, -h + 0.03 + r), Vector2(xo, h - 0.03 - r), Vector2(xi, h + 0.11 - r)]:
		out.push_back(Vector3(side * q.x, stretch.x + q.y, z))
		out.push_back(Vector3(side * q.x, stretch.x + q.y, -z))
	return out


static func ear_hulls(foot: float, top: float) -> Array[Shape3D]:
	var out: Array[Shape3D] = []
	for s in stretches(foot, top):
		for side: float in [1.0, -1.0]:
			out.append(Made.hull(Geo.rounded_cloud(ear(s, side), EAR_ROUND)))
	return out


# Near each end of the straight stem a slate collar runs round it, dipping on the front and back faces. Each stretch
# between them carries, front and back, a slate panel ribbed in pale grey inside a pale border between two cyan lines, and
# an ear out each side with a slate pad on its faces.
static func draw_trim(m: Model, foot: float, top: float) -> void:
	var t := 0.07
	var c := 0.1
	var hw := WIDTH / 2 - BEVEL
	for q: Vector2 in [Vector2(top - 0.45, 1), Vector2(foot + 0.25, -1)]:
		var ye := q.x + q.y * c
		var line := PackedVector2Array([Vector2(-hw, ye), Vector2(-hw + c, q.x), Vector2(hw - c, q.x), Vector2(hw, ye)])
		for i in range(3, -1, -1):
			line.push_back(line[i] - Vector2(0, q.y * t))
		_both(m, DEPTH / 2, Surf.patch(line), Paint.SLATE, 0)
		for yaw: float in [PI / 2, -PI / 2]:
			var b := Basis(Vector3.UP, yaw)
			m.add(Surf.rect(DEPTH - 2 * BEVEL, t), Paint.SLATE, Transform3D(b, b * Vector3(0, ye - q.y * t / 2, WIDTH / 2 + Paint.OFF / 2)))
	var pw := WIDTH * 0.42
	for s in stretches(foot, top):
		var y := Vector2(0, s.x)
		var h := s.y
		var ribs := maxi(3, roundi((h - 0.16) / 0.11))
		var pitch := (h - 0.16) / ribs
		_both(m, DEPTH / 2, Surf.patch(Poly.round_rect(pw + 0.08, h + 0.08, 0.12, y)), Paint.PALE, 0)
		_both(m, DEPTH / 2, Surf.patch(Poly.round_rect(pw, h, 0.09, y)), Paint.SLATE, 1)
		for i in ribs:
			_both(m, DEPTH / 2, Surf.patch(Poly.round_rect(pw - 0.12, pitch * 0.45, 0.015, y + Vector2(0, (i + 0.5) * pitch - (h - 0.16) / 2), 2)), Paint.PALE, 2)
		for x: float in [-1.0, 1.0]:
			_both(m, DEPTH / 2, Surf.patch(Poly.round_rect(0.035, h * 0.9, 0.0175, y + Vector2(x * (pw / 2 + 0.1), 0), 3)), Paint.GLOW_CYAN, 0)
			m.add(Surf.rounded_pairs(ear(s, x), EAR_ROUND), Paint.WHITE)
			_both(m, EAR_DEPTH / 2, Surf.patch(Poly.round_rect(0.11, h * 0.37, 0.05, y + Vector2(x * (WIDTH / 2 + 0.08), 0))), Paint.SLATE, 0)


# Paint on the faces at +-z, `layer` coats up.
static func _both(m: Model, z: float, s: Surf, paint: Material, layer: int) -> void:
	for yaw: float in [0.0, PI]:
		var b := Basis(Vector3.UP, yaw)
		m.add(s, paint, Transform3D(b, b * Vector3(0, 0, z + Paint.OFF / 2 + layer * Paint.LAYER)))
