class_name Play
extends Node3D
# Play mode: a level, the ball, the camera behind it and what is drawn over them. The arrow keys or WASD, the mouse or
# a finger steer the camera's heading, and the throttle pushes the ball along it.

signal left
signal again
signal onward

const FOV := 50.0

var level: Dictionary

var _sim: Sim
var _scenery := Scenery.new()
var _stage := Stage.new()
var _ball := Ball.new()
var _camera := Camera3D.new()
var _controls: Controls
var _overlay: Control
var _stats: Stats
var _goal: Dictionary
var _admin: bool
var _has_next: bool
# The heading, and where it was before the latest step.
var _yaw := 0.0
var _yaw_was := 0.0
var _time := 0.0
var _falls := 0
var _done := false
var _sim_ms := 0.0
var _pause: Control
var _tune: Control


# `from`, {at, yaw}, starts the ball there instead of on the start pad. `admin` (played from the admin panel or the
# editor) adds the feel-tuning panel. `has_next` offers the level after this one at the finish.
func _init(on_level: Dictionary, from := {}, admin := false, has_next := false) -> void:
	level = on_level
	_admin = admin
	_has_next = has_next
	for p: Dictionary in level.pieces:
		if p.type == "goal":
			_goal = p
	_stage.show_level(level)
	_camera.fov = FOV
	_camera.near = 0.1
	_camera.far = 1000
	for n: Node3D in [_scenery, _stage, _ball, _camera]:
		add_child(n)
	_yaw = from.get("yaw", 0.0)
	_yaw_was = _yaw
	_sim = Sim.new(level, from.get("at"))

	_overlay = Ui.over(self)
	_controls = Controls.new(_overlay)
	_controls.looked.connect(_look)
	_controls.lost_mouse.connect(func() -> void: _set_paused(true))
	add_child(_controls)
	_stats = Stats.new()
	_overlay.add_child(_stats)
	var menu := Ui.ghost("Menu", func() -> void: _set_paused(true))
	var hud := Ui.row([Ui.spacer(), Ui.ghost("Tune (T)", _toggle_tune) if admin else null, menu], 12)
	for b in hud.get_children():
		if b is Button:
			b.focus_mode = Control.FOCUS_NONE
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := Ui.margin(hud, 12, 12, 12, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_overlay.add_child(top)


func _ready() -> void:
	_camera.make_current()
	_controls.lock()
	_show_frame(1)


func show_hud(on: bool) -> void:
	_overlay.visible = on
	if not on:
		_controls.release()


func _exit_tree() -> void:
	if _sim:
		_sim.free_world()
		_sim = null


# --- Playing ---

func _look(px: float) -> void:
	if _done or _pause:
		return
	# Both ends of the frame's blend turn, so the view answers at once.
	_yaw -= px * Tuning.t.mouse_sens
	_yaw_was -= px * Tuning.t.mouse_sens


func _physics_process(_delta: float) -> void:
	if _done or _pause:
		return
	var t0 := Time.get_ticks_usec()
	_sim.settle()
	var p := _sim.ball.at.origin
	if _touches_goal(p):
		_finish()
		return
	if p.y < _sim.respawn_y:
		_fall()
	_controls.read()
	_yaw_was = _yaw
	_yaw -= _controls.steer * Tuning.t.yaw_rate * Sim.STEP
	_sim.tick(_controls.throttle, -sin(_yaw), -cos(_yaw))
	_time += Sim.STEP
	_sim_ms += (Time.get_ticks_usec() - t0) / 1000.0


# Touching the beam anywhere along its height wins, airborne included.
func _touches_goal(p: Vector3) -> bool:
	if _goal.is_empty():
		return false
	var r := Level.BALL_RADIUS
	return Vector2(p.x - _goal.x, p.z - _goal.z).length() < _goal.r * 0.7 + r and p.y > _goal.y - r and p.y < _goal.y + Level.GOAL_BEAM_H


func _process(delta: float) -> void:
	# Frames fall between physics steps: each is drawn as far between the last two as its moment is.
	_show_frame(1.0 if _done or _pause else Engine.get_physics_interpolation_fraction())
	_stats.count(delta, _sim_ms)
	_sim_ms = 0
	if _tune:
		_tune.offset_top = 170 if _stats.visible else 56


func _show_frame(f: float) -> void:
	_sim.settle()
	_stage.pose(_sim, f)
	var at := _sim.ball.was.interpolate_with(_sim.ball.at, f)
	_ball.pose(at)
	aim(_camera, at.origin, lerpf(_yaw_was, _yaw, f))
	_scenery.follow(_camera.position)


# The camera sits locked behind and above the ball, pitched so the frame's bottom edge falls `cam_ball_gap` ball
# heights below it: the ball rides low in the view and the rest of the frame is level and sky.
static func aim(camera: Camera3D, p: Vector3, yaw: float) -> void:
	var t := Tuning.t
	camera.position = p + Vector3(sin(yaw) * t.cam_dist, t.cam_height, cos(yaw) * t.cam_dist)
	var bottom := p.y - Level.BALL_RADIUS * (1 + 2 * t.cam_ball_gap)
	var pitch := atan2(bottom - camera.position.y, t.cam_dist) + deg_to_rad(camera.fov / 2)
	camera.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)


func _fall() -> void:
	_falls += 1
	_sim.respawn()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			if not _done:
				_set_paused(not _pause)
		KEY_T:
			if _admin:
				_toggle_tune()
		KEY_R:
			if not _done and not _pause:
				_fall()
		_: return
	get_viewport().set_input_as_handled()


# --- What opens over the game ---

func _finish() -> void:
	_done = true
	_sim.paused = true
	_controls.release()
	var before: Variant = Settings.read("best", level.id, null)
	var best: bool = before == null or _time < before
	if best:
		Settings.write("best", level.id, _time)
	var retry := Ui.button("Retry", again.emit)
	var next := Ui.button("Next", onward.emit) if _has_next else null
	_overlay.add_child(Ui.centre(Ui.glass_panel(14, 32, 24, Ui.column([
		Ui.heading("Level complete"),
		_centred("Time %s%s" % [Ui.time_text(_time), " · new best" if best else ""]),
		_centred("Falls %d" % _falls),
		Ui.margin(Ui.row([retry, next, Ui.ghost("Menu", left.emit)], 10, true), 0, 12, 0, 0),
	], 4))))
	(next if next else retry).grab_focus(true)


static func _centred(text: String) -> Label:
	var l := Ui.label(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# The in-game menu stops the clock and the physics.
func _set_paused(on: bool) -> void:
	if _done or on == (_pause != null):
		return
	_sim.paused = on
	if not on:
		_pause.queue_free()
		_pause = null
		_controls.lock()
		return
	_controls.release()
	var card := Ui.glass_panel(14, 32, 24)
	_pause = Ui.shade(_overlay, card)
	_pause_menu(card)


func _pause_menu(card: Control) -> void:
	Ui.clear(card)
	var resume := Ui.button("Resume", _set_paused.bind(false))
	var stack := Ui.column([resume, Ui.ghost("Restart", again.emit), Ui.ghost("Settings", _pause_settings.bind(card)), Ui.ghost("Quit", left.emit)], 10)
	stack.custom_minimum_size.x = 200
	card.add_child(Ui.column([Ui.heading("Paused"), stack], 16))
	resume.grab_focus(true)


func _pause_settings(card: Control) -> void:
	Ui.clear(card)
	card.add_child(Ui.column([Ui.heading("Settings"), Options.panel(), Ui.row([Ui.ghost("Back", _pause_menu.bind(card))], 0, true)], 14))


# Every feel dial, live.
func _toggle_tune() -> void:
	if _tune:
		_tune.queue_free()
		_tune = null
		_controls.lock()
		return
	_controls.release()
	var out := TextEdit.new()
	out.editable = false
	out.custom_minimum_size.y = 90
	out.add_theme_font_override("font", Ui.font(&"mono"))
	out.add_theme_font_size_override("font_size", 11)
	out.text = Tuning.as_json()
	var rows := Ui.column([], 4)
	for key: String in Tuning.RANGES:
		if key in Tuning.PLAYER_KEYS or key in Tuning.FIXED_KEYS:
			continue
		var r: Array = Tuning.RANGES[key]
		var at := Ui.label(str(Tuning.t.get(key)), 13, &"mono")
		var slider := GlassSlider.new(r[0], r[1], r[2], Tuning.t.get(key), Tuning.defaults.get(key))
		slider.track_color = Color(Ui.INK, 0.15)
		slider.changed.connect(func(v: float) -> void:
			Tuning.t.set(key, v)
			Tuning.save()
			at.text = str(v)
			out.text = Tuning.as_json())
		rows.add_child(Ui.column([Ui.row([Ui.label(key, 13), Ui.spacer(), at]), slider], 0))
	rows.add_child(Ui.row([
		Ui.button("Reset", func() -> void:
			Tuning.reset()
			_toggle_tune()
			_toggle_tune()),
		Ui.ghost("Copy", func() -> void: DisplayServer.clipboard_set(out.text)),
	], 6))
	rows.add_child(out)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	_tune = PanelContainer.new()
	_tune.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.92), 12, 12, 12))
	_tune.add_child(scroll)
	_tune.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_tune.offset_left = -272
	_tune.offset_right = -12
	_tune.offset_bottom = -12
	_overlay.add_child(_tune)
