class_name Controls
extends Node
# What the player's hands ask for: a steer and a throttle from -1 to 1, and turns of the view by mouse or finger.

# The mouse or a finger dragged this many UI pixels to the right.
signal looked(px: float)
# The game took the mouse, or lost it to another window.
signal lost_mouse

# How far a touch stick is pushed for all of its throw, in UI pixels.
const STICK := 70.0
const GROUP := &"controls"

var steer := 0.0
var throttle := 0.0

var _bar: ThrottleBar
var _stick := Vector2.ZERO
var _mouse_down := false
var _finger := -1
var _finger_from: Vector2


# `overlay` takes the touch slider.
func _init(overlay: Control) -> void:
	add_to_group(GROUP)
	_bar = ThrottleBar.new()
	overlay.add_child(_bar)
	refresh()


# --- The player's settings, remembered ---

# On, the mouse is the game's while playing and turns the camera as far as you like. Off, drag to turn.
static func mouse_lock() -> bool:
	return Settings.read("controls", "mouse_lock", true)


static func set_mouse_lock(on: bool) -> void:
	Settings.write("controls", "mouse_lock", on)
	if not on:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# On, a slider on the left throttles and a drag anywhere else turns. Off, a drag is a joystick.
static func touch_slider() -> bool:
	return Settings.read("controls", "touch_slider", OS.has_feature("mobile"))


static func set_touch_slider(on: bool) -> void:
	Settings.write("controls", "touch_slider", on)
	(Engine.get_main_loop() as SceneTree).call_group(GROUP, "refresh")


func refresh() -> void:
	_bar.visible = touch_slider()
	_bar.value = 0
	_stick = Vector2.ZERO


# --- Reading them ---

# Takes the mouse for the game, if the player has that on.
func lock() -> void:
	if mouse_lock():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func release() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mouse_down = false


func read() -> void:
	steer = clampf(_axis(KEY_D, KEY_RIGHT, KEY_A, KEY_LEFT) + _stick.x, -1, 1)
	throttle = clampf(_axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN) + _stick.y + _bar.value, -1, 1)


# Keys by where they sit, so WASD stays a cross on any keyboard layout.
static func _axis(more: Key, more_too: Key, less: Key, less_too: Key) -> float:
	var up := Input.is_physical_key_pressed(more) or Input.is_physical_key_pressed(more_too)
	var down := Input.is_physical_key_pressed(less) or Input.is_physical_key_pressed(less_too)
	return float(up) - float(down)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger < 0:
			_finger = event.index
			_finger_from = event.position
		elif not event.pressed and event.index == _finger:
			_finger = -1
			_stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _finger:
		if touch_slider():
			looked.emit(event.relative.x)
		else:
			var d: Vector2 = (event.position - _finger_from) / STICK
			_stick = Vector2(clampf(d.x, -1, 1), clampf(-d.y, -1, 1))
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton:
		_mouse_down = event.pressed
		if event.pressed:
			lock()
	elif event is InputEventMouseMotion and (_mouse_down or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		looked.emit(event.relative.x)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			release()
			lost_mouse.emit()
	elif what == NOTIFICATION_EXIT_TREE:
		release()


# A see-through throttle on the left, up to roll forward and down to roll back, springing back when let go.
class ThrottleBar:
	extends Control

	var value := 0.0:
		set(v):
			value = v
			queue_redraw()
	var _held := -1

	func _init() -> void:
		set_anchors_preset(PRESET_BOTTOM_LEFT)
		material = Ui.glass()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
			var h := minf(get_viewport_rect().size.y * 0.44, 280) if is_inside_tree() else 280.0
			if size != Vector2(66, h):
				size = Vector2(66, h)
				position = Vector2(20, get_viewport_rect().size.y - 24 - h)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and _held < 0:
				_held = event.index
				_set_from(event.position.y)
			elif not event.pressed and event.index == _held:
				_held = -1
				value = 0
		elif event is InputEventScreenDrag and event.index == _held:
			_set_from(event.position.y)

	func _set_from(y: float) -> void:
		value = clampf((size.y / 2 - y) / (size.y / 2 - 27), -1, 1)

	func _draw() -> void:
		var bar := Ui.box(Color(1, 1, 1, 0.26), 33)
		bar.border_color = Color(1, 1, 1, 0.5)
		bar.set_border_width_all(1)
		draw_style_box(bar, Rect2(Vector2.ZERO, size))
		draw_rect(Rect2(14, size.y / 2 - 1, size.x - 28, 2), Color(1, 1, 1, 0.55))
		var knob := Ui.box(Color(1, 1, 1, 0.5), 27)
		knob.border_color = Color(1, 1, 1, 0.85)
		knob.set_border_width_all(1)
		draw_style_box(knob, Rect2(size.x / 2 - 27, size.y / 2 - value * (size.y / 2 - 27) - 27, 54, 54))
