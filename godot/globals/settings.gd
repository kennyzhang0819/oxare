extends Node
# What the player chose and their best times, kept in one small file. Change a choice with put(), which saves it and
# tells whoever listens.

signal changed

# The checks keep theirs elsewhere.
var path := "user://oxare.cfg"

# How fast steering turns the view, in radians a second, and the mouse, in radians a point it moves.
var turn_speed := 1.8
var mouse_speed := 0.0025
# While playing, the mouse is the game's. Off, it turns the view only with a button held.
var hold_mouse := true
var camera_distance := 4.0
var camera_height := 2.0
var quality := Quality.guess()
var fullscreen := false
var vsync := true
var show_stats := false

var _file := ConfigFile.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if _file.load(path) == OK and _file.has_section("settings"):
		for key in _file.get_section_keys("settings"):
			if key in self:
				set(key, _file.get_value("settings", key))
	_apply()


func put(key: StringName, value: Variant) -> void:
	set(key, value)
	_file.set_value("settings", key, value)
	_file.save(path)
	_apply()
	changed.emit()


func _apply() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	if fullscreen != (window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]):
		window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fullscreen"):
		put(&"fullscreen", not fullscreen)


# --- Best times, by level id ---

# INF for a level never finished.
func best_time(level: String) -> float:
	return _file.get_value("best", level, INF)


# Keeps a time if it is the best yet. True if so.
func offer_time(level: String, time: float) -> bool:
	if time >= best_time(level):
		return false
	_file.set_value("best", level, time)
	_file.save(path)
	return true


static func time_text(seconds: float) -> String:
	return "%d:%05.2f" % [floori(seconds / 60), fmod(seconds, 60)] if is_finite(seconds) else "-:--.--"
