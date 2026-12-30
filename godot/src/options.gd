class_name Options
# The player's own settings, shown in the pause menu and under Options on the home screen.


static func panel() -> VBoxContainer:
	var out := Ui.column([
		_dial("Turn speed (keys)", "yaw_rate", false),
		_dial("Mouse sensitivity", "mouse_sens", false),
		_switch("Lock mouse to camera", "On: the game takes the mouse, which then turns the camera as far as you like; Esc lets it go. Off: drag to turn", Controls.mouse_lock(), Controls.set_mouse_lock),
		_dial("Camera distance", "cam_dist", true),
		_dial("Camera height", "cam_height", true),
		_switch("Touch slider", "On a touch screen: a slider on the left throttles (up forward, down back) and a drag anywhere else turns. Off: a drag is a joystick", Controls.touch_slider(), Controls.set_touch_slider),
		_switch("Fullscreen (F11)", "Fill the screen", is_fullscreen(), set_fullscreen),
		_switch("Performance stats", "While playing, in the top right: frame rate, script and physics time, draw calls and triangles, resolution and memory", Stats.enabled(), Stats.set_enabled),
	], 10)
	out.custom_minimum_size.x = 260
	return out


# Speeds read as a share of their default, camera distances in units.
static func _dial(text: String, key: String, units: bool) -> Control:
	var range_of: Array = Tuning.RANGES[key]
	var usual: float = Tuning.defaults.get(key)
	var shown := func(v: float) -> String: return str(snappedf(v, 0.01)).trim_suffix(".0") if units else "%d%%" % roundi(v / usual * 100)
	var at := Ui.label(shown.call(Tuning.t.get(key)), 13, &"mono", Color(Ui.INK, 0.7))
	var slider := GlassSlider.new(range_of[0], range_of[1], range_of[2], Tuning.t.get(key), usual)
	slider.changed.connect(func(v: float) -> void:
		Tuning.t.set(key, v)
		Tuning.save()
		at.text = shown.call(v))
	return Ui.column([Ui.row([Ui.label(text, 14), Ui.spacer(), at]), slider], 2)


static func _switch(text: String, why: String, on: bool, set_to: Callable) -> Control:
	var out := Ui.row([Ui.label(text, 14), Ui.spacer(), GlassSwitch.new(on, set_to)])
	out.tooltip_text = why
	return out


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


static func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	Settings.write("game", "fullscreen", on)
