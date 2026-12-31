@tool
class_name Moves
extends Resource
# The dials the figure moves by, kept in moves.tres. Pressing T while playing turns them live. How it feels is judged by
# playing it, so don't change these unasked.

@export_group("Running")
@export_range(2, 14, 0.1) var run_speed := 6.6
## How fast it gets going, stops, and changes its way in the air, in units a second each second.
@export_range(5, 150, 1) var start := 60.0
@export_range(5, 150, 1) var stop := 75.0
@export_range(2, 100, 1) var air := 30.0
## How fast it turns to where it goes, in radians a second.
@export_range(2, 40, 0.5) var turn := 15.0

@export_group("Jumping")
## As high as a jump goes when its key is held. A lantern is 1 high.
@export_range(0.3, 5, 0.05) var jump_height := 1.45
## The pull on it going up, and coming down or let go early.
@export_range(5, 80, 0.5) var rise_gravity := 24.0
@export_range(5, 100, 0.5) var fall_gravity := 38.0
## Seconds after leaving an edge it can still jump, and before landing a jump is already remembered.
@export_range(0, 0.4, 0.01) var late := 0.1
@export_range(0, 0.4, 0.01) var early := 0.13

@export_group("Carrying")
## How fast it shoves a lantern it walks into.
@export_range(0, 6, 0.1) var shove := 2.6

@export_group("Camera")
@export_range(2, 16, 0.1) var view_distance := 7.0
## Degrees it looks down at first.
@export_range(0, 80, 1) var view_down := 16.0
## How far the view comes round by itself to where it runs, in radians a second.
@export_range(0, 4, 0.05) var view_follows := 0.7
