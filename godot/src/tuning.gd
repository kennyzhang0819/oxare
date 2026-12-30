class_name Tuning
extends RefCounted
# The feel dials, live in play through `Tuning.t`. The player's own settings are kept apart from the rest.

# What each dial does is in docs/levels.md "Controls". The user judges feel by playing: don't change these unasked.
var gravity := 5.0
var throttle_force := 10.0
var climb_assist := 0.4
var max_speed := 6.9
var linear_damping := 0.8
var angular_damping := 0.8
var yaw_rate := 1.8
var mouse_sens := 0.0025
var cam_dist := 4.0
var cam_height := 2.0
var cam_ball_gap := 0.9
var wall_grip := 1.0
var slide_mass := 0.75
var slide_drag := 0.3
var slide_friction := 0.4
var prop_damping := 0.8
var bumper_bounce := 0.8
var bumper_kick := 2.0
var magnet_force := 21.0
var magnet_hold := 0.8
var magnet_falloff := 2.0
var belt_speed := 3.0

# Each dial's [min, max, step], in the order the panel lists them.
const RANGES := {
	"gravity": [1.0, 25.0, 0.5],
	"throttle_force": [1.0, 40.0, 0.5],
	"climb_assist": [0.0, 1.0, 0.05],
	"max_speed": [1.0, 20.0, 0.05],
	"linear_damping": [0.0, 4.0, 0.05],
	"angular_damping": [0.0, 4.0, 0.05],
	"yaw_rate": [0.5, 6.0, 0.1],
	"mouse_sens": [0.0005, 0.01, 0.0005],
	"cam_dist": [3.0, 7.0, 0.25],
	"cam_height": [1.0, 4.0, 0.25],
	"cam_ball_gap": [0.0, 3.0, 0.1],
	"wall_grip": [0.0, 1.0, 0.05],
	"slide_mass": [0.1, 3.0, 0.05],
	"slide_drag": [0.0, 10.0, 0.25],
	"slide_friction": [0.0, 15.0, 0.25],
	"prop_damping": [0.0, 5.0, 0.1],
	"bumper_bounce": [0.0, 2.0, 0.05],
	"bumper_kick": [0.0, 15.0, 0.5],
	"magnet_force": [0.0, 30.0, 0.5],
	"magnet_hold": [0.0, 0.9, 0.05],
	"magnet_falloff": [1.0, 4.0, 0.25],
	"belt_speed": [0.0, 25.0, 0.5],
}
# The player's settings (Options and the pause menu), left alone by the tune panel and its Reset.
const PLAYER_KEYS: Array[String] = ["yaw_rate", "mouse_sens", "cam_dist", "cam_height"]
# Settled: not in the panel and never read back, so they are what the code says.
const FIXED_KEYS: Array[String] = ["bumper_bounce", "bumper_kick", "magnet_force", "magnet_hold", "magnet_falloff"]

static var t := Tuning.new()
static var defaults := Tuning.new()


static func load_saved() -> void:
	for key: String in RANGES:
		if key in FIXED_KEYS:
			continue
		var v: Variant = Settings.read("tuning", key, null)
		if v is float or v is int:
			t.set(key, clampf(v, RANGES[key][0], RANGES[key][1]) if key in PLAYER_KEYS else float(v))


# Only dials that differ from the defaults are kept, so a new default reaches untouched ones.
static func save() -> void:
	for key: String in RANGES:
		var v: float = t.get(key)
		Settings.write("tuning", key, null if v == defaults.get(key) else v)


static func reset() -> void:
	for key: String in RANGES:
		if not key in PLAYER_KEYS:
			t.set(key, defaults.get(key))
	save()


static func as_json() -> String:
	var out := {}
	for key: String in RANGES:
		out[key] = t.get(key)
	return JSON.stringify(out, " ", false)
