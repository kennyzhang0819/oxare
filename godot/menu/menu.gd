class_name Menu
extends Node3D
# The title screen, the options and the level select. Behind them is the level the player is up to, standing in its weather,
# or for a room the hero alone on the plane, looking out at the great ring.

# Which page is open first; set before this enters the tree.
var first_page := &"Home"

# Where the hero stands and which way it looks, and where it is seen from.
const _STANDS := Vector3(1.05, 0, -1.2)
const _LOOKS := 0.12
const _WATCHED := Vector3(-0.5, 0.95, 3.4)

var _time := 0.0
var _eye: Transform3D
var _figure: Figure

@onready var _camera: Camera3D = $Camera
@onready var _pages: Array[Control] = [%Home, %Levels, %Options]


func _ready() -> void:
	var up_to := _up_to()
	_show_backdrop(up_to)
	%Continue.text = "CONTINUE" if is_finite(Settings.best_time(Game.CATALOG.shown()[0].shown()[0].id())) else "PLAY"
	%Continue.pressed.connect(func() -> void: Game.play(up_to.scene))
	%ToLevels.pressed.connect(_open.bind(%Levels))
	%ToOptions.pressed.connect(_open.bind(%Options))
	%Quit.pressed.connect(get_tree().quit)
	%Quit.visible = not OS.has_feature("web") and not OS.has_feature("ios")
	%Levels.left.connect(_open.bind(%Home))
	%OptionsBack.pressed.connect(_open.bind(%Home))
	_open(_pages[_pages.find_custom(func(p: Control) -> bool: return p.name == first_page)])


# The first level never finished, or the very first once all are.
func _up_to() -> LevelEntry:
	for world in Game.CATALOG.shown():
		for entry in world.shown():
			if not is_finite(Settings.best_time(entry.id())):
				return entry
	return Game.CATALOG.shown()[0].shown()[0]


func _show_backdrop(entry: LevelEntry) -> void:
	var level: Level = load(entry.scene).instantiate()
	$World.style = level.look()
	if level is Room:
		level.free()
		_figure = Figure.new()
		add_child(_figure)
		_figure.position = _STANDS
		_figure.rotation.y = _LOOKS
		_eye = Transform3D(Basis.IDENTITY, _WATCHED).looking_at(_WATCHED + Vector3(-1.2, 1.9, -20))
		_process(0)
		return
	add_child(level)
	var from: Camera3D = level.get_node_or_null(^"Picture")
	# Seen from further back than its picture, which is framed close.
	_eye = (from.global_transform if from else Transform3D(Basis.IDENTITY, Vector3(0, 6, 14))).translated_local(Vector3(0, 0, 9))
	_process(0)


# The eye sways to and fro about what it looks at.
func _process(delta: float) -> void:
	_time += delta
	if _figure:
		_figure.move(delta)
	# About the hero where there is one, and about the middle of a level further off.
	var about := _STANDS if _figure else _eye * Vector3(0, 0, -20)
	var turned := Transform3D(Basis(Vector3.UP, (0.05 if _figure else 0.22) * sin(_time * 0.13)), Vector3.ZERO)
	_camera.global_transform = Transform3D(Basis.IDENTITY, about) * turned * Transform3D(Basis.IDENTITY, -about) * _eye


func _open(page: Control) -> void:
	for p in _pages:
		p.visible = p == page
	if page == %Levels:
		%Levels.take_focus()
	else:
		(%Continue if page == %Home else %OptionsBack).grab_focus(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not %Home.visible:
		_open(%Home)
		get_viewport().set_input_as_handled()
