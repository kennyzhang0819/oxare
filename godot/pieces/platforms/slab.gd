@tool
class_name Slab
extends Platform
# A rectangle of floor. Turned over on its side it is a wall, or a bank. A Hole put under it as a child cuts through it.

# What its middle is made of. Whichever it is, the ball rolls on it alike.
enum Surface { PLATES, GLASS, GRATING, SLATS }

const _SIDE_STEP := 1.0

## Width (x) and length (z), in units.
@export var size := Vector2(8, 16):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)
## What the frame is filled with. Grating and slats are for a plain rectangle without holes; any other shape gets plates.
@export var surface := Surface.PLATES:
	set(v):
		surface = v
		Made.again(self)
## Degrees it is wrung round along its length: level at its near end (+z), all of the turn at its far one.
@export_range(-180, 180, 1, "suffix:°") var twist := 0.0:
	set(v):
		twist = v
		Made.again(self)
## Degrees it is rolled up along its length, up if positive and down if negative. 180 is half a loop.
@export_range(-360, 360, 1, "suffix:°") var curl := 0.0:
	set(v):
		curl = v
		Made.again(self)
@export_group("Outline")
## How far this corner sits outside the rectangle, across (x) and along (y). Negative is inside.
@export var corner_nw := Vector2.ZERO:
	set(v):
		corner_nw = v
		Made.again(self)
## How far this corner sits outside the rectangle, across (x) and along (y). Negative is inside.
@export var corner_ne := Vector2.ZERO:
	set(v):
		corner_ne = v
		Made.again(self)
## How far this corner sits outside the rectangle, across (x) and along (y). Negative is inside.
@export var corner_se := Vector2.ZERO:
	set(v):
		corner_se = v
		Made.again(self)
## How far this corner sits outside the rectangle, across (x) and along (y). Negative is inside.
@export var corner_sw := Vector2.ZERO:
	set(v):
		corner_sw = v
		Made.again(self)
## How far the middle of each side bulges out: far (-z), right (+x), near (+z), left (-x).
@export var bows := Vector4.ZERO:
	set(v):
		bows = v
		Made.again(self)


func is_shaped() -> bool:
	return corner_nw or corner_ne or corner_se or corner_sw or bows


func is_bent() -> bool:
	return twist != 0 or curl != 0


# The far, right, near and left sides, clockwise from above, each from its first corner to its last.
func sides() -> Array[PackedVector2Array]:
	var h := size / 2
	var nw := Vector2(-h.x - corner_nw.x, -h.y - corner_nw.y)
	var ne := Vector2(h.x + corner_ne.x, -h.y - corner_ne.y)
	var se := Vector2(h.x + corner_se.x, h.y + corner_se.y)
	var sw := Vector2(-h.x - corner_sw.x, h.y + corner_sw.y)
	return [_bowed(nw, ne, bows.x), _bowed(ne, se, bows.y), _bowed(se, sw, bows.z), _bowed(sw, nw, bows.w)]


# A side bulging `bow` out at its middle: a quadratic curve through its ends.
static func _bowed(a: Vector2, b: Vector2, bow: float) -> PackedVector2Array:
	var length := a.distance_to(b)
	if bow == 0.0 or length < 1e-6:
		return PackedVector2Array([a, b])
	var middle := (a + b) / 2 + Vector2(b.y - a.y, a.x - b.x) / length * (2 * bow)
	var n := clampi(ceili(length / _SIDE_STEP), 2, 32)
	var out := PackedVector2Array()
	for k in n + 1:
		var t := float(k) / n
		out.push_back(a.lerp(middle, t).lerp(middle.lerp(b, t), t))
	return out


func outline() -> PackedVector2Array:
	if not is_shaped():
		return Poly.rect(size.x, size.y)
	var out := PackedVector2Array()
	for side in sides():
		out.append_array(side.slice(0, side.size() - 1))
	return out


# The roll at local z, in radians.
func twist_at(z: float) -> float:
	return deg_to_rad(twist) * clampf(0.5 - z / size.y, 0, 1)


# A point of the flat slab carried round its curl.
func _curl_point(v: Vector3) -> Vector3:
	var r := size.y / deg_to_rad(curl)
	var a := (size.y / 2 - v.z) / r
	return Vector3(v.x, r * (1 - cos(a)) + v.y * cos(a), size.y / 2 - r * sin(a) + v.y * sin(a))


# A point of the flat slab where its twist and curl put it.
func bend(v: Vector3) -> Vector3:
	if twist:
		v = Basis(Vector3.BACK, twist_at(v.z)) * v
	return _curl_point(v) if curl else v


func _cuts() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if not is_bent():
		for n in get_children():
			if n is Hole:
				out.append(n.outline())
	return out


func _shaped() -> PlatformMesh:
	var m := PlatformMesh.new(size.x, size.y)
	m.cuts = _cuts()
	m.open = FRAME if _is_open() else 0.0
	if is_shaped():
		m.outline = outline()
	if twist:
		m.twist = twist_at
	if curl:
		m.deform = _curl_point
	return m


func _is_open() -> bool:
	return surface in [Surface.GRATING, Surface.SLATS] and not is_bent() and not is_shaped() and _cuts().is_empty() and minf(size.x, size.y) > 2 * FRAME + 0.2


func _wear(made: PlatformMesh) -> void:
	if _is_open():
		super(made)
		Made.mesh(self, Model.shared("open slab %s %s" % [surface, size], _draw_open))
	elif surface == Surface.GLASS:
		var rest := PlatformMesh.PAINTS.duplicate()
		rest.erase(PlatformMesh.FACE)
		Made.mesh(self, made.mesh(rest))
		Made.mesh(self, made.mesh({PlatformMesh.FACE: Paint.GLASS}), Transform3D.IDENTITY, false)
	else:
		super(made)


# The frame's inside, and across it thin slats on two black beams, or a grating of thin bars on edge.
func _draw_open(m: Model) -> void:
	var gap := size - 2 * Vector2(FRAME, FRAME)
	m.add(Surf.wall(Poly.rect(gap.x, gap.y), THICKNESS, true), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, -THICKNESS, 0)))
	if surface == Surface.SLATS:
		var n := Machined.steps(gap.y)
		var pitch := gap.y / n
		var slat := Surf.rounded_box(Vector3(gap.x, 0.1, pitch - 0.08), 0.025, 1)
		for k in n:
			m.put(slat, Paint.WHITE, Vector3(0, -0.05, -gap.y / 2 + (k + 0.5) * pitch))
		for x: float in [-gap.x / 4, gap.x / 4]:
			m.put(Surf.box(Vector3(0.12, 0.24, gap.y)), Paint.BLACK, Vector3(x, -0.22, 0))
		return
	var bars := Machined.steps(gap.x)
	for k in range(1, bars):
		m.put(Surf.box(Vector3(Machined.BAR, 0.24, gap.y)), Paint.WHITE, Vector3(-gap.x / 2 + k * gap.x / bars, -0.12, 0))
	var ties := maxi(1, roundi(gap.y / 1.3))
	for k in range(1, ties):
		m.put(Surf.box(Vector3(gap.x, 0.14, 0.05)), Paint.BLACK, Vector3(0, -0.1, -gap.y / 2 + k * gap.y / ties))


func _solidify(made: PlatformMesh) -> void:
	if is_bent() or is_shaped() or not _cuts().is_empty():
		super(made)
	else:
		Made.shape(body, made.hull())


func _lay(on: FloorMesh) -> void:
	if not is_bent():
		for region in Poly.cut_region(outline(), _cuts()):
			var loops: Array[PackedVector3Array] = []
			for loop: PackedVector2Array in region:
				loops.append(flat_loop(loop))
			on.lay(loops)
		return
	# Half a unit along, and one across a twist.
	var n := maxi(1, ceili(size.y * 2))
	var k := maxi(1, ceili(size.x)) if twist else 1
	var cell := size / Vector2(k, n)
	for i in n:
		for j in k:
			var at := -size / 2 + Vector2(j, i) * cell
			on.lay([flat_loop(PackedVector2Array([at, at + Vector2(cell.x, 0), at + cell, at + Vector2(0, cell.y)]))], outline(), bend)
