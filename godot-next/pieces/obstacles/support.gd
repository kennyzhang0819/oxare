@tool
class_name Support
extends AnimatableBody3D
# Three pillars that hold one platform up over another. Its origin is on the lower one's edge, at its surface, with +z
# out over the drop: each pillar runs out of the side wall, bends up and meets the upper one's underside.

const _FOOT := 0.05

## Across all three pillars.
@export_range(2, 40, 0.5, "or_greater") var width := 6.0:
	set(v):
		width = v
		Made.again(self)
## From the lower platform's surface to the upper one's.
@export_range(2, 40, 0.5, "or_greater") var height := 4.0:
	set(v):
		height = v
		Made.again(self)
## How far out from the wall the pillars stand.
@export_range(0.4, 6, 0.05, "or_greater") var reach := 0.5:
	set(v):
		reach = v
		Made.again(self)
## Turned over: it runs out of the upper platform's wall and down onto the lower one.
@export var hanging := false:
	set(v):
		hanging = v
		Made.again(self)


func _ready() -> void:
	_build()


func _bend() -> float:
	return maxf(0.05, reach - PillarParts.DEPTH / 2 - _FOOT)


# Where the bend ends and the straight stem starts.
func _stem_foot() -> float:
	return -Platform.THICKNESS / 2 + PillarParts.DEPTH / 2 + _bend()


func _build() -> void:
	Made.clear(self)
	Made.mesh(self, Model.shared("support %s %s %s %s" % [width, height, reach, hanging], _draw))
	var foot := _stem_foot()
	var top := height - Platform.THICKNESS
	var stem := Made.box(Vector3(PillarParts.WIDTH, top - foot, PillarParts.DEPTH))
	var ears := PillarParts.ear_hulls(foot, top)
	var bend := _bend_hulls()
	for at in _stands():
		Made.shape(self, stem, at * Transform3D(Basis.IDENTITY, Vector3(0, (foot + top) / 2, 0)))
		for s: Shape3D in ears + bend:
			Made.shape(self, s, at)


# Each pillar's place, stood on its own axis; one hanging from above is turned over about its platform's middle.
func _stands() -> Array[Transform3D]:
	var home := Transform3D(Basis(Vector3.BACK, PI), Vector3(0, -Platform.THICKNESS, 0)) if hanging else Transform3D.IDENTITY
	var out: Array[Transform3D] = []
	for k: float in [-1.0, 0.0, 1.0]:
		out.append(home * Transform3D(Basis.IDENTITY, Vector3(k * (width - PillarParts.WIDTH) / 2, 0, reach)))
	return out


func _draw(m: Model) -> void:
	var body := _body()
	for at in _stands():
		m.frame = at
		m.add(body, Paint.WHITE)
		PillarParts.draw_trim(m, _stem_foot(), height - Platform.THICKNESS)


# One pillar: the stem from the upper platform's underside straight down, a quarter bend toward -z, and a short foot
# running into the lower platform's side wall.
func _body() -> Surf:
	var d := PillarParts.DEPTH
	var b := PillarParts.BEVEL
	var ri := _bend()
	var ro := ri + d
	var top := height - Platform.THICKNESS
	var y1 := -Platform.THICKNESS / 2 + d / 2
	var y0 := y1 - d
	var c := Vector2(-d / 2 - ri, y1 + ri)
	# A hair inside the wall, so no seam shows.
	var wall := -reach - 0.05
	# The outline is x = local z, y = y, inset by the bevel.
	var s := PackedVector2Array([Vector2(d / 2 - b, top - b), Vector2(-d / 2 + b, top - b)])
	for k in 17:
		s.push_back(c + Vector2.from_angle(-PI / 2 * k / 16) * (ri + b))
	s.push_back(Vector2(wall, y1 - b))
	s.push_back(Vector2(wall, y0 + b))
	for k in 17:
		s.push_back(c + Vector2.from_angle(-PI / 2 + PI / 2 * k / 16) * (ro - b))
	var out := Surf.new()
	out.append(Surf.bar(s, PillarParts.WIDTH - 2 * b, b), Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)))
	return out


func _bend_hulls() -> Array[Shape3D]:
	var d := PillarParts.DEPTH
	var ri := _bend()
	var c := Vector2(-d / 2 - ri, _stem_foot())
	var secs: Array[PackedVector2Array] = [PackedVector2Array([Vector2(-reach, c.y - ri), Vector2(-reach, c.y - ri - d)])]
	for k in 5:
		var u := Vector2.from_angle(-PI / 2 + PI / 2 * k / 4)
		secs.append(PackedVector2Array([c + u * ri, c + u * (ri + d)]))
	var out: Array[Shape3D] = []
	for k in secs.size() - 1:
		var pts := PackedVector3Array()
		for q in secs[k] + secs[k + 1]:
			for x: float in [-0.5, 0.5]:
				pts.push_back(Vector3(x * PillarParts.WIDTH, q.y, q.x))
		out.append(Made.hull(pts))
	return out


func _get_configuration_warnings() -> PackedStringArray:
	return ["Its bend reaches past the top of its pillars: make it taller, or its reach shorter."] if _stem_foot() > height - Platform.THICKNESS - 0.3 else []
