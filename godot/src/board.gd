class_name Board
extends RefCounted
# The circuit board every obstacle carries: one CPU, buses of parallel traces leaving its pins and bending at 45
# degrees to end in vias, two status lights, all in greys. Traces never cross: everything drawn is stamped into a mask
# that later ones avoid.

const PITCH := 6.0
const TRACE := 2.2
const SQRT1_2 := 0.7071067811865476
const DIRS: Array[Vector2] = [Vector2(1, 0), Vector2(SQRT1_2, SQRT1_2), Vector2(0, 1), Vector2(-SQRT1_2, SQRT1_2), Vector2(-1, 0), Vector2(-SQRT1_2, -SQRT1_2), Vector2(0, -1), Vector2(SQRT1_2, -SQRT1_2)]

var _s: Svg
var _rnd: Textures.Rnd
var _w: float
var _h: float
var _round: bool
var _mask := PackedByteArray()
var _mw: int
var _mh: int
# The cells of a disc about its centre, by radius.
var _discs := {}


# A board filling the rectangle, drawn `k` times up so its lines stay bold; `cpu` is the chip's size before that.
# `round_board` makes it a round one inside the rectangle.
static func draw(s: Svg, x: float, y: float, w: float, h: float, seed_value: int, cpu: float, k := 2.7, round_board := false) -> void:
	s.raw('<g transform="translate(%.3f %.3f) scale(%.4f)">' % [x, y, k])
	Board.new(s, w / k, h / k, seed_value, cpu, round_board)
	s.raw("</g>")


func _init(s: Svg, w: float, h: float, seed_value: int, cpu: float, round_board: bool) -> void:
	_s = s
	_w = w
	_h = h
	_round = round_board
	_rnd = Textures.Rnd.new(seed_value)
	_mw = ceili(w) + 1
	_mh = ceili(h) + 1
	_mask.resize(_mw * _mh)
	for r: int in [2, 3, 5]:
		var cells: Array[Vector2i] = []
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy <= r * r:
					cells.append(Vector2i(dx, dy))
		_discs[r] = cells
	var c := Palette.BOARD
	if round_board:
		s.circle(w / 2, h / 2, minf(w, h) / 2 + 4, c.edge)
		s.circle(w / 2, h / 2, minf(w, h) / 2, c.board)
	else:
		s.rect(-4, -4, w + 8, h + 8, c.edge)
		s.rect(0, 0, w, h, c.board)
	_rnd.next()

	# One square CPU in the middle with pins all round, every pin routed out as far as the board allows.
	var x := roundf((w - cpu) / 2)
	var y := roundf((h - cpu) / 2)
	_mark_rect(x - 6, y - 6, cpu + 12, cpu + 12)
	s.raw('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="none" stroke="%s" stroke-width="0.8"/>' % [x - 5.5, y - 5.5, cpu + 11, cpu + 11, Svg.css(c.pad)])
	var count := floori((cpu - 4) / PITCH)
	var sides: Array[Array] = [[Vector2(x + cpu / 2, y), 6], [Vector2(x + cpu / 2, y + cpu), 2], [Vector2(x, y + cpu / 2), 4], [Vector2(x + cpu, y + cpu / 2), 0]]
	for side in sides:
		var o := DIRS[side[1]]
		var n := Vector2(-o.y, o.x)
		for i in count:
			var from: Vector2 = side[0] + n * ((i - (count - 1) / 2.0) * PITCH)
			var box := Rect2(from, Vector2.ZERO).expand(from + o * 4)
			box = Rect2(box.position - n.abs() * 1.2, box.size + n.abs() * 2.4)
			s.rect(box.position.x, box.position.y, box.size.x, box.size.y, c.pad)
	s.rect(x, y, cpu, cpu, c.chip)
	s.rect(x + 1.5, y + 1.5, cpu - 3, cpu - 3, c.chip_top)
	s.circle(x + 4.5, y + 4.5, 1.6, c.edge)
	for side in sides:
		_bus(side[0] + DIRS[side[1]] * 4, side[1], count)

	for i in 2:
		for t in 30:
			var lx := 6 + _rnd.next() * (w - 16)
			var ly := 6 + _rnd.next() * (h - 12)
			if _rect_free(lx - 2, ly - 2, 8.5, 6.6):
				_mark_rect(lx - 2, ly - 2, 8.5, 6.6)
				s.rect(lx, ly, 4.5, 2.6, c.trace)
				break


func _inside(v: Vector2, m: float) -> bool:
	if _round:
		return v.distance_to(Vector2(_w, _h) / 2) <= minf(_w, _h) / 2 - m
	return v.x >= m and v.y >= m and v.x <= _w - m and v.y <= _h - m


func _disc_free(v: Vector2, r: int) -> bool:
	var o := Vector2i((v + Vector2(0.5, 0.5)).floor())
	for d: Vector2i in _discs[r]:
		var i := o + d
		if i.x >= 0 and i.y >= 0 and i.x < _mw and i.y < _mh and _mask[i.y * _mw + i.x]:
			return false
	return true


func _mark_disc(v: Vector2, r: int) -> void:
	var o := Vector2i((v + Vector2(0.5, 0.5)).floor())
	for d: Vector2i in _discs[r]:
		var i := o + d
		if i.x >= 0 and i.y >= 0 and i.x < _mw and i.y < _mh:
			_mask[i.y * _mw + i.x] = 1


func _rect_free(x: float, y: float, w: float, h: float) -> bool:
	if not _inside(Vector2(x, y), 2) or not _inside(Vector2(x + w, y + h), 2):
		return false
	for j in range(floori(y), floori(y + h) + 1):
		for i in range(floori(x), floori(x + w) + 1):
			if i >= 0 and j >= 0 and i < _mw and j < _mh and _mask[j * _mw + i]:
				return false
	return true


func _mark_rect(x: float, y: float, w: float, h: float) -> void:
	for j in range(maxi(0, floori(y)), mini(_mh, floori(y + h) + 1)):
		for i in range(maxi(0, floori(x)), mini(_mw, floori(x + w) + 1)):
			_mask[j * _mw + i] = 1


# A centre line from `start`: a short straight, then a few 45-degree bends, never more than 90 off its heading.
func _route(start: Vector2, dir: int) -> PackedVector2Array:
	var pts := PackedVector2Array([start])
	var d := dir
	var side := 1 if _rnd.next() < 0.5 else -1
	var legs := 2 + floori(_rnd.next() * 3)
	for i in legs:
		if i > 0:
			if absi((d + side - dir + 12) % 8 - 4) > 2:
				side = -side
			d = (d + side + 8) % 8
			if _rnd.next() < 0.6:
				side = -side
		var l := 10 + _rnd.next() * 10 if i == 0 else 40 + _rnd.next() * 120 if i == legs - 1 else 24 + _rnd.next() * 40
		pts.push_back(pts[-1] + DIRS[d] * l)
	return pts


# A line's copy at distance `o`; mitred corners keep a bus evenly spaced through its bends.
static func _offset(pts: PackedVector2Array, o: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var last := pts.size() - 1
	for i in pts.size():
		var a := (pts[i] - pts[i - 1]).normalized().orthogonal() * -1 if i > 0 else Vector2.ZERO
		var b := (pts[i + 1] - pts[i]).normalized().orthogonal() * -1 if i < last else Vector2.ZERO
		out.push_back(pts[i] + ((a + b) / (1 + a.dot(b)) if i > 0 and i < last else a + b) * o)
	return out


# How far a trace can run before it nears the board's edge or anything already placed.
func _reach(pts: PackedVector2Array, skip: float) -> float:
	var s := 0.0
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1])
		var u := (pts[i + 1] - pts[i]) / l
		for t in ceili(l):
			var v := pts[i] + u * t
			if s + t >= skip and not (_inside(v, 6) and _disc_free(v, 3)):
				return maxf(0, s + t - 4)
		s += l
	return maxf(0, s - 4)


static func _cut(pts: PackedVector2Array, length: float) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1])
		if l >= length:
			out.push_back(pts[i].lerp(pts[i + 1], length / l))
			return out
		out.push_back(pts[i + 1])
		length -= l
	return out


func _bus(mid: Vector2, dir: int, count: int) -> void:
	var centre := _route(mid, dir)
	var runs: Array[PackedVector2Array] = []
	for k in count:
		var pts := _offset(centre, (k - (count - 1) / 2.0) * PITCH)
		var length := _reach(pts, 9) - (k % 2) * 7
		if length > 8:
			runs.append(_cut(pts, length))
	for pts in runs:
		_s.line(pts, Palette.BOARD.trace, TRACE, false, true)
		for i in pts.size() - 1:
			var l := pts[i].distance_to(pts[i + 1])
			for t in ceili(l):
				_mark_disc(pts[i] + (pts[i + 1] - pts[i]) / l * t, 2)
		_s.circle(pts[-1].x, pts[-1].y, 2.8, Palette.BOARD.pad)
		_s.circle(pts[-1].x, pts[-1].y, 1.2, Palette.BOARD.hole)
		_mark_disc(pts[-1], 5)
