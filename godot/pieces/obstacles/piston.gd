@tool
class_name Piston
extends Node3D
# A steel plate let into a platform that comes up out of it on a dark ram, waits, and sinks back flush. A line of light runs
# round where. It lifts what is on it and blocks what is not. Its origin is on the surface.

# Its mean speed up, in units a second; it goes down at half of it.
const _SPEED := 2.5
# Sunk, its solid top is a hair under the surface, so the ball never feels it, and what is drawn a hair over.
const _SUNK := 0.02
const _LINE := 0.035
const _CAP := 0.2

## Width (x) and length (z) of the block.
@export var size := Vector2(2, 2):
	set(v):
		size = v.max(Vector2(0.4, 0.4))
		Made.again(self)
## How high it comes up.
@export_range(0.4, 8, 0.1, "or_greater") var rise := 1.2:
	set(v):
		rise = v
		Made.again(self)
## Seconds it stays up.
@export_range(0, 10, 0.1, "or_greater", "suffix:s") var up := 1.0
## Seconds it stays down.
@export_range(0, 10, 0.1, "or_greater", "suffix:s") var down := 1.5
## Seconds into its round it begins.
@export_range(0, 60, 0.1, "or_greater", "suffix:s") var head_start := 0.0

@onready var _block: AnimatableBody3D = $Block


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		_raise(0.35)
		return
	_raise(0)
	var t := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(maxf(down, 0.01))
	t.tween_method(_raise, 0.0, 1.0, rise / _SPEED)
	t.tween_interval(maxf(up, 0.01))
	t.tween_method(_raise, 1.0, 0.0, 2 * rise / _SPEED)
	if head_start > 0:
		t.custom_step(head_start)


func _raise(share: float) -> void:
	_block.position.y = lerpf(-_SUNK, rise, share)


func _build() -> void:
	Made.clear(self)
	Made.clear(_block)
	var tall := rise + 0.3
	var foot := Vector3(0, -tall, 0)
	Made.mesh(_block, Model.shared("piston %s %s" % [size, rise], _draw_block.bind(tall)), Transform3D(Basis.IDENTITY, foot + Vector3(0, _SUNK + Paint.OFF, 0)))
	Made.shape(_block, Made.box(Vector3(size.x, tall, size.y), 0.05), Transform3D(Basis.IDENTITY, foot / 2))
	Made.mesh(self, Model.shared("piston seat %s %s" % [size, rise], _draw_seat))


# The plate and the ram under it: a dark block in four steel corner posts.
func _draw_block(m: Model, tall: float) -> void:
	m.put(Surf.rounded_box(Vector3(size.x, _CAP, size.y), 0.03, 2), Paint.WHITE, Vector3(0, tall - _CAP / 2, 0))
	var post := 0.14
	var under := tall - _CAP
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.put(Surf.rounded_box(Vector3(post, under, post), 0.025, 1), Paint.WHITE, Vector3(x * (size.x - post) / 2, under / 2, z * (size.y - post) / 2))
	m.put(Surf.box(Vector3(size.x - 0.16, under, size.y - 0.16)), Paint.BLACK, Vector3(0, under / 2, 0))
	m.put(Surf.box(Vector3(size.x - 0.06, 0.03, size.y - 0.06)), Paint.LIGHT, Vector3(0, under - 0.015, 0))


# The line round it on the deck, and its housing under the platform if it needs one.
func _draw_seat(m: Model) -> void:
	m.add(Surf.frame(size.x + 0.1, size.y + 0.1, 0.06), Paint.BLACK, Transform3D(Surf.FLAT, Vector3(0, Paint.LAYER, 0)))
	m.add(Surf.frame(size.x + 0.1 + 2 * _LINE, size.y + 0.1 + 2 * _LINE, _LINE), Paint.LIGHT, Transform3D(Surf.FLAT, Vector3(0, Paint.OFF, 0)))
	var deep := rise + 0.45 - Platform.THICKNESS
	if deep > 0:
		m.put(Surf.rounded_box(Vector3(size.x + 0.2, deep + 0.1, size.y + 0.2), 0.05, 2), Paint.IRON, Vector3(0, -Platform.THICKNESS - deep / 2 + 0.05, 0))
