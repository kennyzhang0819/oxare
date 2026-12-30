class_name Wedge
# The kicker's shape: a slope up toward -z, with a level deck past its high edge if it has one, and narrower at the top on
# a side kicker. It is solid as a whole, a little below the surface it stands on too, so it meets it in a crease. Drawn, it
# is a row of thin steel ribs on edge, each a slope and a back leg with nothing under them, and light runs up between.

const SINK := 0.2
const _RIB := 0.06
const _PITCH := 0.26
# How deep the slope of a rib is, straight down, and how wide its back leg and deep its deck.
const _DEEP := 0.17
const _LEG := 0.14

var width: float
var length: float
var height: float
var deck: float
var top: float
# Narrows toward its left side instead of its right.
var mirrored: bool


func _init(size: Vector3, deck_length := 0.0, top_width := 0.0, mirror := false) -> void:
	width = size.x
	height = size.y
	length = size.z
	deck = deck_length
	top = top_width if top_width > 0 else width
	mirrored = mirror


func key() -> String:
	return "wedge %s %s %s %s %s %s" % [width, height, length, deck, top, mirrored]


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


func draw(m: Model) -> void:
	# An even number of gaps, for a white one at either side.
	var n := 2 * maxi(1, roundi(width / _PITCH / 2))
	var stand := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
	var front := (length + deck) / 2
	for k in n + 1:
		var x := lerpf(-width / 2 + _RIB / 2, width / 2 - _RIB / 2, float(k) / n)
		var up := _reach_at(x)
		# Every other one black, with a line of light on its slope, a hair over its edge.
		var lit := k % 2 == 1 and up > 0.3
		m.add(Machined.blade(_rib(up), _RIB), Paint.BLACK if lit else Paint.WHITE, Transform3D(stand, Vector3(x, 0, 0)))
		if lit:
			var way := Vector2(length, height) * up
			m.add(Surf.rect(0.024, way.length() - 0.16), Paint.RUN, Transform3D(Basis(Vector3.RIGHT, atan2(height, length)) * Surf.FLAT, Vector3(x, height * up / 2 + 0.018, front - length * up / 2)))
	for z: float in [front - 0.22 * length / maxf(height, 0.5), -front + _LEG / 2]:
		m.put(Surf.box(Vector3(width - 0.04, 0.05, 0.07)), Paint.BLACK, Vector3(0, 0.03, z))


# The share of its height it reaches at `x`: all of it, but for a side kicker's narrowing side.
func _reach_at(x: float) -> float:
	if is_equal_approx(top, width):
		return 1
	var off := (x + width / 2 if not mirrored else width / 2 - x) / (width - top)
	return clampf(off, 0.06, 1)


# One rib from the side, z as x, reaching that share of the height.
func _rib(up: float) -> PackedVector2Array:
	var front := (length + deck) / 2
	var steep := height / length
	var h := height * up
	var out := PackedVector2Array([Vector2(front, 0), Vector2(front - length * up, h), Vector2(-front, h), Vector2(-front, 0)])
	# The opening under it: along the ground, up the back leg, along under the deck if there is one, and down the slope.
	var foot := front - _DEEP / steep
	var leg := -front + _LEG
	var ceiling := h - _LEG
	var under := (front - leg) * steep - _DEEP
	if up < 1 or minf(under, ceiling) < 0.12:
		return out
	out.append(Vector2(leg, 0))
	if under > ceiling:
		out.append_array([Vector2(leg, ceiling), Vector2(front - (ceiling + _DEEP) / steep, ceiling)])
	else:
		out.append(Vector2(leg, under))
	out.append(Vector2(foot, 0))
	return out
