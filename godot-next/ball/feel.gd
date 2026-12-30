@tool
class_name Feel
extends Resource
# The dials the game is played by, kept in feel.tres. Pressing T while playing turns them live. How it feels is judged by
# playing it, so don't change these unasked.

@export_group("Ball")
## Pull of gravity on everything.
@export_range(1, 25, 0.5) var gravity := 5.0
## How hard the throttle pushes.
@export_range(1, 40, 0.5) var throttle_force := 10.0
## Share of a slope's pull the throttle is spared when it pushes against it.
@export_range(0, 1, 0.05) var climb_assist := 0.4
## Level speed the throttle alone never takes the ball past.
@export_range(1, 20, 0.05) var max_speed := 6.9
@export_range(0, 4, 0.05) var linear_damping := 0.8
@export_range(0, 4, 0.05) var angular_damping := 0.8
## Share of its weight a wall holds up when the ball is pressed against it in the air.
@export_range(0, 1, 0.05) var wall_grip := 1.0

@export_group("Camera")
## Ball heights between the ball and the bottom of the view.
@export_range(0, 3, 0.1) var cam_ball_gap := 0.9

@export_group("Loose props")
@export_range(0, 5, 0.1) var prop_damping := 0.8
@export_range(0.1, 3, 0.05) var slide_mass := 0.75
## Slowing of a let-go slider, by how fast it goes and whatever its speed.
@export_range(0, 10, 0.05) var slide_drag := 0.3
@export_range(0, 15, 0.05) var slide_friction := 0.4

@export_group("Launchers")
## Share of its speed a bumper throws the ball back with, and the least it ever throws with.
@export_range(0, 2, 0.05) var bumper_bounce := 0.8
@export_range(0, 15, 0.5) var bumper_kick := 2.0
@export_range(0, 25, 0.5) var belt_speed := 3.0

@export_group("Magnets")
@export_range(0, 30, 0.5) var magnet_force := 21.0
## Most of the throttle's push a magnet may hold against, so the ball can always be driven off.
@export_range(0, 0.9, 0.05) var magnet_hold := 0.8
@export_range(1, 4, 0.25) var magnet_falloff := 2.0
