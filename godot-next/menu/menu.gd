class_name Menu
extends Node3D
# The title screen, the options and the level select, over the level the player is up to, standing in its weather.

# Which page is open first; set before this enters the tree.
var first_page := &"Home"

var _time := 0.0
var _eye: Transform3D

@onready var _world: Surroundings = $World
@onready var _camera: Camera3D = $Camera
@onready var _pages: Array[Control] = [%Home, %Levels, %Options]


func _ready() -> void:
	var up_to := _up_to()
	_show_backdrop(up_to)
	%Continue.text = "CONTINUE" if is_finite(Settings.best_time(Game.CATALOG.worlds[0].shown()[0].id())) else "PLAY"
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
	for world in Game.CATALOG.worlds:
		for entry in world.shown():
			if not is_finite(Settings.best_time(entry.id())):
				return entry
	return Game.CATALOG.worlds[0].shown()[0]


func _show_backdrop(entry: LevelEntry) -> void:
	var level: Level = load(entry.scene).instantiate()
	add_child(level)
	_world.style = level.style
	var from: Camera3D = level.get_node_or_null(^"Picture")
	# Seen from further back than its picture, which is framed close.
	_eye = (from.global_transform if from else Transform3D(Basis.IDENTITY, Vector3(0, 6, 14))).translated_local(Vector3(0, 0, 9))
	_process(0)


# The eye sways to and fro about what it looks at.
func _process(delta: float) -> void:
	_time += delta
	var about := _eye * Vector3(0, 0, -20)
	var turned := Transform3D(Basis(Vector3.UP, 0.22 * sin(_time * 0.13)), Vector3.ZERO)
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
