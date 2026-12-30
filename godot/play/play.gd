class_name Play
extends Node3D
# One level being played: the ball set down in it, the clock, the falls, and what opens over the view.

# Set before this enters the tree. `entry` is null for a level the catalog doesn't list.
var level: Level
var entry: LevelEntry

var time := 0.0
var falls := 0

var _done := false

@onready var _world: Surroundings = $World
@onready var _ball: Ball = $Ball
@onready var _camera: ChaseCamera = $Camera
@onready var _player: Player = $Player
@onready var _hud: Hud = $Overlay/Hud
@onready var _pause: PauseMenu = $Overlay/PauseMenu
@onready var _finish: FinishCard = $Overlay/FinishCard
@onready var _tuning: TuningPanel = $Overlay/Tuning


func _ready() -> void:
	add_child(level)
	move_child(level, 0)
	_world.style = level.style
	var from := level.start_place()
	_ball.place(from)
	_camera.look(from.basis.get_euler().y)
	level.finished.connect(_on_finished)
	_ball.fell.connect(func() -> void: falls += 1)
	_player.called_away.connect(_set_paused.bind(true))
	_hud.menu_pressed.connect(_set_paused.bind(true))
	_pause.resumed.connect(_set_paused.bind(false))
	for card: Control in [_pause, _finish]:
		card.again.connect(Game.play.bind(level.scene_file_path))
		card.left.connect(Game.show_menu.bind(&"Levels"))
	_player.take_hold()


func _physics_process(delta: float) -> void:
	if _done:
		_camera.turn(0.12 * delta)
	else:
		time += delta


func _process(_delta: float) -> void:
	_hud.show_run(time, falls)


func _set_paused(on: bool) -> void:
	if _done or on == get_tree().paused:
		return
	get_tree().paused = on
	_pause.visible = on
	if on:
		_player.let_go()
	else:
		_player.take_hold()


# The ball drifts up the beam as the view circles it.
func _on_finished() -> void:
	if _done:
		return
	_done = true
	_player.queue_free()
	_ball.float_up()
	var best := entry != null and Settings.offer_time(entry.id(), time)
	_finish.open(time, best, falls, Game.CATALOG.after(entry) if entry else null)


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed(&"pause"):
		_set_paused(true)
	elif event.is_action_pressed(&"back_to_start"):
		_ball.fell_out()
	elif OS.is_debug_build() and event.is_action_pressed(&"tune"):
		_tuning.visible = not _tuning.visible
		if _tuning.visible:
			_player.let_go()
		else:
			_player.take_hold()
	elif OS.is_debug_build() and event.is_action_pressed(&"next_style"):
		_next_style(-1 if Input.is_key_pressed(KEY_SHIFT) else 1)
	else:
		return
	get_viewport().set_input_as_handled()


# Steps through every style there is, to try a level in each.
func _next_style(by: int) -> void:
	var all := Style.all()
	_world.style = all[posmod(all.find(_world.style) + by, all.size())]
	_hud.tell(_world.style.title)
