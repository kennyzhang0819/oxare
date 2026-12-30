class_name Textures
# Every texture, drawn from the palette the first time something wears it. `glow` variants are the lit parts alone on
# black, for the emission slot.

const BELT_TILE := 1.5

static var _made := {}


static func of(key: StringName) -> Texture2D:
	if not _made.has(key):
		_made[key] = _make(key)
	return _made[key]


static func _make(key: StringName) -> Texture2D:
	match key:
		&"tiles": return _tiles()
		&"edge": return _edge(false)
		&"edge_glow": return _edge(true)
		&"belt": return _belt(false)
		&"belt_glow": return _belt(true)
		&"panel": return _panel(false)
		&"panel_glow": return _panel(true)
		&"pillar": return _pillar()
		&"crate": return _crate(false)
		&"crate_glow": return _crate(true)
		&"goal_disc": return _goal_disc()
		&"pad_top": return _pad_top(false)
		&"pad_glow": return _pad_top(true)
		&"pad_centre": return _pad_centre()
		&"grille": return _grille()
		&"barrier_panel": return _board_plate(512, 140, 8, 23, 24, 2.7)
		&"stool_top": return _board_plate(256, 128, 8, 7, 22, 2.6)
		&"bumper_top": return _board_plate(256, 256, 11, 31, 26, 2.6, true)
		&"barrel_panel": return _board_plate(120, 200, 6, 41, 18, 2.6)
		&"cube_face": return _cube(Palette.CUBE.plate, true, false)
		&"cube_face_glow": return _cube(Palette.CUBE.plate, true, true)
		&"cube_top": return _cube(Palette.CUBE.top, false, false)
		&"cube_top_glow": return _cube(Palette.CUBE.top, false, true)
		&"aura": return _aura()
		&"ball": return _ball("map")
		&"ball_glow": return _ball("glow")
		&"ball_rough": return _ball("rough")
	push_error("no texture called %s" % key)
	return null


# The web version's little random generator, so every board and tile falls the same way.
class Rnd:
	var s: int

	func _init(seed_value: int) -> void:
		s = seed_value

	func next() -> float:
		s = (s * 1664525 + 1013904223) & 0xFFFFFFFF
		return s / 4294967296.0


static func _tiles() -> Texture2D:
	var n := 16
	var px := 64
	var out := Image.create_empty(n * px, n * px, false, Image.FORMAT_RGBA8)
	var rnd := Rnd.new(7)
	var taken := {}
	for y in n:
		for x in n:
			if taken.has(y * n + x):
				continue
			var wide := x + 1 < n and not taken.has(y * n + x + 1) and rnd.next() < 0.35
			if wide:
				taken[y * n + x + 1] = true
			var w := (2 if wide else 1) * px
			var k := 1 - (1 + floorf(rnd.next() * Palette.TILE_SHADES)) * Palette.TILE_STEP
			var light := Palette.shade(Palette.PLATFORM.tile, k + 2 * Palette.TILE_STEP)
			var dark := Palette.shade(Palette.PLATFORM.tile, k - 2 * Palette.TILE_STEP)
			out.fill_rect(Rect2i(x * px, y * px, w, px), Palette.shade(Palette.PLATFORM.tile, k))
			out.fill_rect(Rect2i(x * px, y * px, w, 2), light)
			out.fill_rect(Rect2i(x * px, y * px, 2, px), light)
			out.fill_rect(Rect2i(x * px, y * px + px - 2, w, 2), dark)
			out.fill_rect(Rect2i(x * px + w - 2, y * px, 2, px), dark)
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)


# Platform wall, bottom to top, alike either way up so a flipped platform looks the same: under each white lip a grey
# strip, then a cyan light line each side of the dark recess. Holes wear it on their inner walls.
static func _edge(glow: bool) -> Texture2D:
	var h := 256
	var out := Image.create_empty(8, h, false, Image.FORMAT_RGBA8)
	var p := Palette.PLATFORM
	for band: Array in [[0.0, 0.28, p.lip], [0.28, 0.33, p.lip_line], [0.33, 0.38, Palette.CYAN], [0.38, 0.62, p.recess], [0.62, 0.67, Palette.CYAN], [0.67, 0.72, p.lip_line], [0.72, 1.0, p.lip]]:
		var y0 := roundi(band[0] * h)
		var col: Color = band[2]
		out.fill_rect(Rect2i(0, y0, 8, roundi(band[1] * h) - y0), Color.BLACK if glow and col != Palette.CYAN else col)
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)


# Treadmill rod: u runs once round the rod, the way its top runs, v along BELT_TILE of its length. Two staggered
# orange chevrons point the way the surface runs under them, between dark grooves along the rod.
static func _belt(glow: bool) -> Texture2D:
	var w := 512.0
	var h := 256.0
	var s := Svg.new(w, h, Color.BLACK if glow else Palette.TREADMILL.rod)
	if not glow:
		for k in 8:
			s.rect(k * w / 8, 0, 3, h, Palette.TREADMILL.groove)
	for c: Vector2 in [Vector2(w * 0.25, h * 0.25), Vector2(w * 0.75, h * 0.75)]:
		s.line(PackedVector2Array([c + Vector2(44, -70), c + Vector2(-44, 0), c + Vector2(44, 70), c + Vector2(78, 70), c + Vector2(-10, 0), c + Vector2(78, -70)]), Palette.TREADMILL.arrow, 10, true)
	return s.texture()


# Blockade side: a circuit board between two stacks of cyan light bars, sized to the 1.6 x 1.1 panel.
static func _panel(glow: bool) -> Texture2D:
	var w := 304.0
	var h := 208.0
	var s := Svg.new(w, h, Color.BLACK if glow else Palette.WHITE, 2)
	for x0: float in [22.0, w - 62]:
		if not glow:
			s.rect(x0 - 6, 18, 52, h - 36, Palette.BLOCKADE.plate)
		for k in 5:
			s.rect(x0, 26 + k * 33.5, 40, 22, Palette.CYAN, 6)
	if not glow:
		Board.draw(s, 96, 26, w - 192, h - 52, 11, 18)
	return s.texture()


# Pillar wrap, once round: three tiers of twelve slats, a cyan band split by a white line above each.
static func _pillar() -> Texture2D:
	var w := 384.0
	var s := Svg.new(w, 256, Palette.PILLAR.white)
	var period := w / 12
	for t in 3:
		var b := t * 82
		s.rect(0, b, w, 16, Palette.CYAN)
		s.rect(0, b + 6, w, 4, Palette.PILLAR.white)
		for k in 12:
			s.rect(roundf(k * period + period * 0.31), b + 22, roundf(period * 0.38), 54, Palette.PILLAR.slate)
	return s.texture()


# Crate face, alike on every side: a white plate crossed by a dark band with stepped ends and a stem up and down to a
# tab at each edge, a framed screen where they cross, and a green bracket round each corner, wrapping its rounding.
static func _crate(glow: bool) -> Texture2D:
	var s := Svg.new(256, 256, Color.BLACK if glow else Palette.CRATE.body, 2)
	var box := func(x0: float, y0: float, x1: float, y1: float, col: Color) -> void: s.rect(x0, y0, x1 - x0, y1 - y0, col)
	var c := Palette.CRATE
	if not glow:
		box.call(106, 40, 150, 216, c.cross)
		box.call(70, 98, 186, 158, c.cross)
		box.call(34, 110, 70, 146, c.cross)
		box.call(186, 110, 222, 146, c.cross)
		for y: float in [28.0, 196.0]:
			box.call(94, y, 162, y + 32, c.cross)
			box.call(110, y + 9, 146, y + 23, c.body)
		for x: float in [42.0, 196.0]:
			for y: float in [119.0, 131.0]:
				box.call(x, y, x + 18, y + 5, c.body)
		for y: float in [70.0, 178.0]:
			box.call(122, y, 134, y + 8, c.body)
		box.call(84, 92, 172, 164, c.cross)
		box.call(92, 100, 164, 156, c.screen)
		box.call(96, 104, 160, 107, c.shine)
	var arm := 66.0
	var t := 18.0
	for x: float in [0.0, 1.0]:
		for y: float in [0.0, 1.0]:
			s.rect(x * (256 - arm), y * (256 - t), arm, t, c.light)
			s.rect(x * (256 - t), y * (256 - arm), t, arm, c.light)
	return s.texture()


# Goal base: a dark disc with light spokes and a hub.
static func _goal_disc() -> Texture2D:
	var s := Svg.new(256, 256, Palette.GOAL.disc)
	var o := Vector2(128, 128)
	for k in 8:
		s.line(PackedVector2Array([o, o + Vector2.from_angle(k * PI / 4) * 256 * 0.46]), Palette.GOAL.spokes, 3)
	s.circle(o.x, o.y, 10, Palette.GOAL.hub)
	return s.texture()


# Start pad rim: white with the cyan ring. Only what lies outside the bowl shows, so the ring is laid out across that.
static func _pad_top(glow: bool) -> Texture2D:
	var s := Svg.new(512, 512, Color.BLACK if glow else Palette.START_PAD.top)
	var q := Level.START_PAD_BOWL / Level.START_PAD_R
	var r0 := 256 * (q + 0.3 * (1 - q))
	var r1 := 256 * (q + 0.55 * (1 - q))
	s.ring(256, 256, (r0 + r1) / 2, r1 - r0, Palette.CYAN)
	return s.texture()


static func _pad_centre() -> Texture2D:
	var s := Svg.new(512, 512, Palette.START_PAD.centre)
	for i in range(5, 0, -1):
		var r := 256 * (i / 5.0) * 0.96
		s.circle(256, 256, r, Palette.START_PAD.centre_dark if i % 2 else Palette.START_PAD.centre_light)
		s.ring(256, 256, r, 4, Palette.START_PAD.groove)
	return s.texture()


static func _grille() -> Texture2D:
	var s := Svg.new(128, 128, Palette.BARRIER.grille)
	for y in range(10, 128, 14):
		s.rect(8, y, 112, 6, Palette.BARRIER.louvre)
	return s.texture()


# A circuit board `m` in from the edges of a w x h plate.
static func _board_plate(w: float, h: float, m: float, seed_value: int, cpu: float, k: float, round_board := false) -> Texture2D:
	var s := Svg.new(w, h, Palette.BOARD.edge, 2)
	Board.draw(s, m, m, w - 2 * m, h - 2 * m, seed_value, cpu, k, round_board)
	return s.texture()


# Cube face: slate, with an octagon in the middle, a plate inside a green glowing border of three dashes a side
# (on every face) or one solid line (on the top).
static func _cube(plate: Color, dashed: bool, glow: bool) -> Texture2D:
	var s := Svg.new(256, 256, Color.BLACK if glow else Palette.CUBE.body, 2)
	var side := 2 * 76 * sin(PI / 8)
	var gap := side / 9
	var dash := (side - 3 * gap) / 3
	var oct := func(r: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for k in 8:
			out.push_back(Vector2(128, 128) + Vector2.from_angle((k + 0.5) * PI / 4) * r)
		return out
	if not glow:
		s.polygon(oct.call(62.0), plate)
	# The pattern starts half a gap in, so every corner falls in a gap.
	s.line(oct.call(76.0), Palette.CUBE.glow, 7, true, false, "%.4f %.4f" % [dash, gap] if dashed else "", dash + gap / 2)
	return s.texture()


# Magnet aura: red, strongest at the magnet's foot and fading to nothing at its reach.
static func _aura() -> Texture2D:
	var g := Gradient.new()
	var r0 := Level.MAGNET_R / Level.MAGNET_REACH
	var offsets := PackedFloat32Array([0.0])
	var colors := PackedColorArray([Color(Palette.MAGNET_AURA, Mats.over_pale(0.55))])
	for k in 17:
		var t := k / 16.0
		offsets.push_back(r0 + (1 - r0) * t)
		colors.push_back(Color(Palette.MAGNET_AURA, Mats.over_pale(0.55 * (1 - t) * (1 - t))))
	g.offsets = offsets
	g.colors = colors
	var out := GradientTexture2D.new()
	out.width = 256
	out.height = 256
	out.gradient = g
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(1.0, 0.5)
	return out


# Bean wrap: u once round, v from tip to tip, drawn to the bean's own size so the pattern never stretches: light caps,
# at each end of the straight part a red, a white and a red stripe, and between them the dark body dotted white in
# staggered rows that go round evenly, so the wrap has no seam.
static func bean(r: float, length: float) -> Texture2D:
	var key := "bean %s %s" % [r, length]
	if _made.has(key):
		return _made[key]
	var px := 160.0
	var dot := 0.055
	var row := 0.22
	var circ := TAU * r
	var w := maxf(8, roundf(px * circ))
	var h := maxf(8, roundf(px * length))
	var s := Svg.new(w, h, Palette.BEAN.cap, 2)
	# A band `a` to `b` along the axis from each tip.
	var band := func(a: float, b: float, col: Color) -> void:
		s.rect(0, px * a, w, px * (b - a), col)
		s.rect(0, px * (length - b), w, px * (b - a), col)
	var in0 := r + 0.17
	band.call(in0, length / 2, Palette.BEAN.body)
	band.call(r - 0.05, r, Palette.BEAN.stripe)
	band.call(r, r + 0.12, Palette.BEAN.band)
	band.call(r + 0.12, in0, Palette.BEAN.stripe)
	var cols := maxi(4, roundi(circ / 0.3))
	var col_w := circ / cols
	var rows := maxi(1, floori((length - 2 * in0 - 2 * dot) / row))
	for i in rows:
		var y := length / 2 + (i - (rows - 1) / 2.0) * row
		for j in cols:
			# Drawn again a turn either side, so one crossing the seam joins up.
			for turn: float in [-circ, 0.0, circ]:
				s.circle(px * (j * col_w + (col_w / 2 if i % 2 else 0.0) + turn), px * y, px * dot, Palette.BEAN.dot)
	_made[key] = s.texture()
	return _made[key]


# Light blue metal split into eight panels by great-circle seams: a dark groove with a bright bevel on each side, and
# cyan light dashes running inside the groove.
static func _ball(which: String) -> Texture2D:
	var w := 1024.0
	var h := 512.0
	var s := Svg.new(w, h, Color("2a2a2a") if which == "rough" else Color.BLACK)
	var b := Palette.BALL
	if which == "map":
		s.raw('<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="0.5" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs><rect width="1024" height="512" fill="url(#g)"/>' % [Svg.css(b.light), Svg.css(b.mid), Svg.css(b.dark)])
	var lines: Array[PackedVector2Array] = []
	var tilt := atan(sqrt(2.0))
	for k in 4:
		for wrap: float in [-1.0, 0.0, 1.0]:
			var pts := PackedVector2Array()
			for i in 257:
				var lon := i / 256.0 * TAU
				var lat := 0.0 if k == 3 else atan(tan(tilt) * sin(lon - k * TAU / 3))
				pts.push_back(Vector2((lon / TAU + wrap) * w + w / 2, (0.5 - lat / PI) * h))
			lines.append(pts)
	var stroke := func(col: Color, width: float, dash: String) -> void:
		for i in lines.size():
			s.line(lines[i], col, width, false, true, dash, floorf(i / 3.0) * 97)
	match which:
		"map":
			stroke.call(b.bevel, 26.0, "")
			stroke.call(b.groove, 14.0, "")
			stroke.call(b.dash, 6.0, "150 90")
		"glow":
			stroke.call(Palette.CYAN, 6.0, "150 90")
		"rough":
			stroke.call(Color("aaaaaa"), 14.0, "")
	return s.texture()
