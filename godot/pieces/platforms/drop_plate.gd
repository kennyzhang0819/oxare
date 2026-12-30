@tool
class_name DropPlate
extends Node3D
# Loose steel tiles hanging side by side in the air that give way: once touched they shiver for a moment, then fall apart,
# and after a while they come back up. Its origin is on their surface.

const THICK := 0.3
const _TILE := 1.0
const _GAP := 0.07
const _DEEP := 14.0
const _FALL := 1.7
const _BACK := 0.7

## Width (x) and length (z).
@export var size := Vector2(3, 3):
	set(v):
		size = v.max(Vector2.ONE)
		Made.again(self)
## Seconds it holds once the ball is on it.
@export_range(0, 5, 0.05, "or_greater", "suffix:s") var holds := 0.6
## Seconds it stays away.
@export_range(0.5, 20, 0.5, "or_greater", "suffix:s") var away := 2.0

var _going := false
var _tiles: Array[MeshInstance3D] = []

@onready var _plate: AnimatableBody3D = $Plate


func _ready() -> void:
	_build()


# The ball says so with every step it rests on it.
func struck_by(_ball: Ball) -> void:
	if _going:
		return
	_going = true
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(_shiver, 0.0, holds, holds)
	t.tween_property(_plate, ^"position", Vector3(0, -_DEEP, 0), _FALL).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_method(_scatter, 0.0, 1.0, _FALL)
	t.tween_interval(away)
	t.tween_callback(_scatter.bind(0.0))
	t.tween_property(_plate, ^"position", Vector3.ZERO, _BACK).from(Vector3(0, -4, 0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: _going = false)


func _shiver(s: float) -> void:
	for i in _tiles.size():
		_tiles[i].position = _place(i) + Vector3(sin(s * 70 + i * 2.1), 0, cos(s * 61 + i * 1.3)) * 0.018


# Each tile drifts off from the middle and tumbles its own way, some falling behind the others.
func _scatter(share: float) -> void:
	for i in _tiles.size():
		var at := _place(i)
		var own := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		_tiles[i].position = at * (1 + 0.5 * share) + Vector3(0, 5 * own * share * share, 0)
		_tiles[i].rotation = Vector3(own - 0.5, 0, 0.5 - fposmod(own * 7, 1.0)) * 3 * share


func _count() -> Vector2i:
	return Vector2i((size / _TILE).round()).max(Vector2i.ONE)


func _place(i: int) -> Vector3:
	var n := _count()
	var pitch := (size + Vector2(_GAP, _GAP)) / Vector2(n)
	var at := (Vector2(i % n.x, floori(float(i) / n.x)) - Vector2(n - Vector2i.ONE) / 2) * pitch
	return Vector3(at.x, 0, at.y)


func _build() -> void:
	Made.clear(_plate)
	_tiles.clear()
	var n := _count()
	var one := (size + Vector2(_GAP, _GAP)) / Vector2(n) - Vector2(_GAP, _GAP)
	for i in n.x * n.y:
		_tiles.append(Made.mesh(_plate, Model.shared("drop tile %s" % one, _draw.bind(one)), Transform3D(Basis.IDENTITY, _place(i))))
	Made.shape(_plate, Made.box(Vector3(size.x, THICK, size.y), 0.05), Transform3D(Basis.IDENTITY, Vector3(0, -THICK / 2, 0)))


# Thin slats on two black bars, with a line of light under the middle.
static func _draw(m: Model, one: Vector2) -> void:
	var gap := 0.08
	var thick := 0.08
	var n := Machined.steps(one.y)
	var slat := Vector3(one.x, thick, (one.y + gap) / n - gap)
	for k in n:
		m.put(Surf.rounded_box(slat, 0.025, 1), Paint.WHITE, Vector3(0, -thick / 2, (k + 0.5) * (slat.z + gap) - (one.y + gap) / 2))
	for x: float in [-1.0, 1.0]:
		m.put(Surf.rounded_box(Vector3(0.1, 0.12, one.y - 0.06), 0.02, 1), Paint.BLACK, Vector3(x * one.x * 0.32, -thick - 0.06, 0))
	m.put(Surf.box(Vector3(0.03, 0.03, one.y - 0.12)), Paint.LIGHT, Vector3(0, -thick - 0.02, 0))
