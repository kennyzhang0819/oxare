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
var paint_strip: Material = Paint.GLOW_ORANGE
# Marks it with < > chevrons at its foot, for one that slides.
var chevrons := false


func _init(size: Vector3, deck_length := 0.0, top_width := 0.0, mirror := false) -> void:
	width = size.x
	height = size.y
	length = size.z
	deck = deck_length
	top = top_width if top_width > 0 else width
	mirrored = mirror


func key() -> String:
	return "wedge %s %s %s %s %s %s %s" % [width, height, length, deck, top, mirrored, chevrons]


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


# A dark tread inset on the slope, pale slats across it and a light strip along each side; the deck carries the same,
# flat, and the back a circuit board.
func draw(m: Model) -> void:
	m.add(Surf.rounded_pairs(_corners(), _round()), Paint.WHITE)
	var along := Vector2(length, height).length()
	m.frame = Transform3D(Basis(Vector3.RIGHT, atan2(height, length)), Vector3(0, height / 2, deck / 2))
	_tread(m, along, func(z: float) -> float: return 0.5 - z / along, chevrons)
	if deck > 0.5:
		m.frame = Transform3D(Basis.IDENTITY, Vector3(0, height, -length / 2))
		_tread(m, deck, func(_z: float) -> float: return 1.0, false)
	m.frame = Transform3D.IDENTITY
	var back := _span((height - 0.15) / height)
	if back.y - back.x > 0.6:
		m.add(Surf.rect(back.y - back.x - 0.4, maxf(0.1, height - 0.3)), Paint.BOARD_WIDE, Transform3D(Basis(Vector3.UP, PI), Vector3((back.x + back.y) / 2, height / 2, -(length + deck) / 2 - Paint.OFF)))


# A tread `long` down local z, lying level. `share` is the height fraction of the slope at each z, so on a side kicker it
# narrows with the solid. `marks` keeps its low end clear of slats for the chevrons.
func _tread(m: Model, long: float, share: Callable, marks: bool) -> void:
	var tl := long - 0.5
	var pl := tl * 0.88
	var ml := minf(0.8, pl * 0.35) if marks else 0.0
	# How far in from each side, a usual kicker's margin shrunk in proportion where the solid is narrower.
	var edge := func(z: float, k: float) -> Vector2:
		var s := _span(share.call(z))
		var g := k * minf(1, (s.y - s.x) / _USUAL_WIDTH)
		return Vector2(s.x + g, s.y - g)
	var margin := 0.42
	var e0: Vector2 = edge.call(-pl / 2, margin)
	var e1: Vector2 = edge.call(pl / 2, margin)
	var r := maxf(0, minf(minf(0.35, (e0.y - e0.x) * 0.45), minf((e1.y - e1.x) * 0.45, pl * 0.45)))
	var plate := Poly.rounded(PackedVector2Array([Vector2(e0.x, pl / 2), Vector2(e0.y, pl / 2), Vector2(e1.y, -pl / 2), Vector2(e1.x, -pl / 2)]), r, 8)
	m.add(Surf.patch(plate), Paint.METAL, Transform3D(Surf.FLAT, Vector3(0, Paint.LAYER, 0)))
	var sl := pl - ml - 0.1
	var n := maxi(3, roundi(sl / 0.22))
	var pitch := sl / n
	for i in n:
		var z := -pl / 2 + 0.05 + (i + 0.5) * pitch
		var cut := Vent.corner_at(pl / 2 - absf(z) - pitch / 4, r)
		var e: Vector2 = edge.call(z, margin + 0.05)
		if e.y - e.x - 2 * cut >= 0.05:
			m.add(Surf.rect(e.y - e.x - 2 * cut, pitch / 2), Paint.PALE, Transform3D(Surf.FLAT, Vector3((e.x + e.y) / 2, 2 * Paint.LAYER, z)))
	if marks:
		Vent.chevrons(m, Transform3D(Surf.FLAT, Vector3(0, 2 * Paint.LAYER, pl / 2 - ml / 2)), 0.42, 0.16, 0.07, 0.05)
	# A strip along each side the whole length, slanting with a side kicker's narrowing one.
	var s0: Vector2 = edge.call(-tl / 2, 0.24)
	var s1: Vector2 = edge.call(tl / 2, 0.24)
	for k in 2:
		var dx := s1[k] - s0[k]
		m.add(Surf.rect(0.12, Vector2(dx, tl).length()), paint_strip, Transform3D(Basis(Vector3.UP, atan2(dx, tl)) * Surf.FLAT, Vector3((s0[k] + s1[k]) / 2, 3 * Paint.LAYER, 0)))
