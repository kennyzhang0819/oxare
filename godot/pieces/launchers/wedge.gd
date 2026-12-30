class_name Wedge
# The kicker's shape: a slope up toward -z, with a level deck past its high edge if it has one, and narrower at the top on
# a side kicker. It reaches a little below the surface it stands on, so it meets it in a crease.

const SINK := 0.2
# The width a tread's margins are drawn for.
const _USUAL_WIDTH := 2.5

var width: float
var length: float
var height: float
var deck: float
var top: float
# Narrows toward its left side instead of its right.
var mirrored: bool
# Marked with < > at its foot and white edges, for one that slides.
var slides := false


func _init(size: Vector3, deck_length := 0.0, top_width := 0.0, mirror := false) -> void:
	width = size.x
	height = size.y
	length = size.z
	deck = deck_length
	top = top_width if top_width > 0 else width
	mirrored = mirror


func key() -> String:
	return "wedge %s %s %s %s %s %s %s" % [width, height, length, deck, top, mirrored, slides]


# Its corner rounding, drawn and solid alike.
func _round() -> float:
	return minf(0.08, minf(width, minf(height, length)) / 2) * 0.99


# Its left and right x at height fraction `s`.
func _span(s: float) -> Vector2:
	var w := lerpf(width, top, clampf(s, 0, 1))
	return Vector2(-width / 2, -width / 2 + w) if mirrored else Vector2(width / 2 - w, width / 2)


# Its corners in pairs, left and right, pulled in to be rounded back out.
func _corners() -> PackedVector3Array:
	var r := _round()
	var front := (length + deck) / 2
	# The outline from the side, as z and y.
	var prof := PackedVector2Array([Vector2(front + SINK * length / height, -SINK)])
	if deck > 0:
		prof.push_back(Vector2(front - length, height))
	prof.push_back(Vector2(-front, height))
	prof.push_back(Vector2(-front, -SINK))
	var out := PackedVector3Array()
	for q in Geometry2D.offset_polygon(prof, -r, Geometry2D.JOIN_MITER)[0]:
		var span := _span(q.y / height)
		var m := (span.x + span.y) / 2
		out.push_back(Vector3(minf(m - 0.01, span.x + r), q.y, q.x))
		out.push_back(Vector3(maxf(m + 0.01, span.y - r), q.y, q.x))
	return out


func hull() -> ConvexPolygonShape3D:
	return Made.hull(Geo.rounded_cloud(_corners(), _round()))


# Iron, with a black tread let into its slope, arrows running up that and a line of light along each edge of it. The deck
# carries the same tread, plain.
func draw(m: Model) -> void:
	m.add(Surf.rounded_pairs(_corners(), _round()), Paint.IRON)
	var along := Vector2(length, height).length()
	m.frame = Transform3D(Basis(Vector3.RIGHT, atan2(height, length)), Vector3(0, height / 2, deck / 2))
	_tread(m, along, func(z: float) -> float: return 0.5 - z / along, true)
	if deck > 0.5:
		m.frame = Transform3D(Basis.IDENTITY, Vector3(0, height, -length / 2))
		_tread(m, deck, func(_z: float) -> float: return 1.0, false)
	m.frame = Transform3D.IDENTITY


# A tread `long` down local z, lying level. `share` is the height fraction of the slope at each z, so on a side kicker it
# narrows with the solid.
func _tread(m: Model, long: float, share: Callable, launches: bool) -> void:
	var tl := long - 0.4
	# How far in from each side, a usual kicker's margin shrunk in proportion where the solid is narrower.
	var edge := func(z: float, k: float) -> Vector2:
		var s := _span(share.call(z))
		var g := k * minf(1, (s.y - s.x) / _USUAL_WIDTH)
		return Vector2(s.x + g, s.y - g)
	var up := func(layer: int, x := 0.0, z := 0.0) -> Transform3D: return Transform3D(Surf.FLAT, Vector3(x, layer * Paint.LAYER, z))
	var far: Vector2 = edge.call(-tl / 2, 0.2)
	var near: Vector2 = edge.call(tl / 2, 0.2)
	m.add(Surf.patch(Poly.rounded(PackedVector2Array([Vector2(near.x, -tl / 2), Vector2(near.y, -tl / 2), Vector2(far.y, tl / 2), Vector2(far.x, tl / 2)]), minf(0.12, (far.y - far.x) * 0.3), 5)), Paint.BLACK, up.call(1))
	# The lines slant with a side kicker's narrowing edge.
	var s0: Vector2 = edge.call(-tl / 2, 0.26)
	var s1: Vector2 = edge.call(tl / 2, 0.26)
	for k in 2:
		var dx := s1[k] - s0[k]
		m.add(Surf.rect(0.07 if slides else 0.03, Vector2(dx, tl).length() - 0.2), Paint.WHITE if slides else Paint.LIGHT, Transform3D(Basis(Vector3.UP, atan2(dx, tl)) * Surf.FLAT, Vector3((s0[k] + s1[k]) / 2, 2 * Paint.LAYER, 0)))
	if not launches:
		return
	for k in 3:
		var z := tl * (0.22 - 0.24 * k)
		var e: Vector2 = edge.call(z, 0.55)
		var w := minf(e.y - e.x, 1.1)
		if w > 0.2:
			var arrow := Surf.arrow(w, minf(0.13, tl * 0.05), 0.55)
			arrow.uv.fill(Vector2(k, 0))
			m.add(arrow, Paint.ARROWS, up.call(3, (e.x + e.y) / 2, z - w * 0.15))
	if slides:
		Machined.sideways(m, up.call(3, 0, tl / 2 - 0.26), 0.42, 0.26, 0.06)
