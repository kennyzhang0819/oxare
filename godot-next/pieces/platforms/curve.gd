@tool
class_name CurvedPlatform
extends Platform
# A bend of floor round its own origin, starting on the right (+x) and turning left. Banked, it leans about the middle of
# one end, which stays where it is, while the other end swings round and settles on the grid.

## Distance from the corner it turns round to its inner edge.
@export_range(0, 60, 0.5, "or_greater") var inner := 8.0:
	set(v):
		inner = maxf(v, 0)
		Made.again(self)
## Distance from the corner it turns round to its outer edge.
@export_range(1, 80, 0.5, "or_greater") var outer := 16.0:
	set(v):
		outer = v
		Made.again(self)
## How far round it goes.
@export_enum("Quarter turn:90", "Half turn:180", "Three quarters:270") var sweep := 90:
	set(v):
		sweep = v
		Made.again(self)
## Degrees it leans. It starts from the end at the right; see Bank From Far End.
@export_range(-60, 60, 1, "suffix:°") var bank := 0.0:
	set(v):
		bank = v
		Made.again(self)
## Leans about its far end instead, so the near one swings.
@export var bank_from_far_end := false:
	set(v):
		bank_from_far_end = v
		Made.again(self)

var _bank: Bank


# How a banked curve's points move: turned about its fixed end, and eased toward where its other end meets the grid.
class Bank:
	var strip: CurveStrip
	var turn: Basis
	var pivot: Vector3
	var nudge: Vector3
	var from_far: bool

	func _init(on: CurveStrip, degrees: float, far_end: bool, place: Transform3D) -> void:
		strip = on
		from_far = far_end
		var near := Vector3(strip.middle, 0, 0)
		var q := strip.at(strip.length, strip.middle)
		var far := Vector3(q.x, 0, q.y)
		var head := strip.heading()
		pivot = far if from_far else near
		turn = Basis(Vector3(head.x, 0, head.y) if from_far else Vector3.BACK, deg_to_rad(degrees))
		# The swinging end lands on a whole cell and half a layer, so what is built on from there lines up.
		var landed := place * (pivot + turn * ((near if from_far else far) - pivot))
		var grid := (landed * Vector3(1, 2, 1)).snappedf(1e-3)
		grid = (grid + Vector3.ONE / 2).floor() / Vector3(1, 2, 1)
		nudge = turn.inverse() * (place.basis.inverse() * (grid - landed))

	func at(v: Vector3) -> Vector3:
		var u := strip.along(Vector2(v.x, v.z)) / strip.length
		var t := clampf(1 - u if from_far else u, 0, 1)
		return pivot + turn * (v + nudge * smoothstep(0, 1, t) - pivot)


func strip() -> CurveStrip:
	return CurveStrip.new(inner, maxf(outer, inner + 1), sweep)


func is_level() -> bool:
	return bank == 0 and super()


func _build() -> void:
	_bank = Bank.new(strip(), bank, bank_from_far_end, transform) if bank else null
	super()


func _shaped() -> PlatformMesh:
	var s := strip()
	var m := PlatformMesh.new(s.length, s.outer - s.inner)
	m.strip = s
	return m


func _wear(made: PlatformMesh) -> void:
	if _bank:
		for i in made.pos.size():
			made.pos[i] = _bank.at(made.pos[i])
	super(made)


func _lay(on: FloorMesh) -> void:
	var s := strip()
	var us := s.stations(CurveStrip.SEGMENTS / 2)
	var edge := PackedVector2Array()
	for u in us:
		edge.push_back(s.at(u, s.outer))
	for i in range(us.size() - 1, -1, -1):
		edge.push_back(s.at(us[i], s.inner))
	var bend := _bank.at if _bank else Callable()
	for i in us.size() - 1:
		on.lay([flat_loop(PackedVector2Array([s.at(us[i], s.inner), s.at(us[i], s.outer), s.at(us[i + 1], s.outer), s.at(us[i + 1], s.inner)]))], edge, bend)
