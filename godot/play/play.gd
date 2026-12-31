class_name Play
extends Node3D
# One level being played, by a Ball (play.tscn) or a Hero on foot (walk.tscn): set down in it, with the clock, the falls,
# and what opens over the view.

# Set before this enters the tree. `entry` is null for a level the catalog doesn't list.
var level: Level
var entry: LevelEntry

var time := 0.0
var falls := 0

var _done := false

# Who is played, a Ball or a Hero, and the eye that goes with it: they share what is called here.
@onready var _who: PhysicsBody3D = %Who
@onready var _camera: Node3D = %Eye
@onready var _player: Hands = %Hands
@onready var _hud: Hud = $Overlay/Hud
@onready var _pause: PauseMenu = $Overlay/PauseMenu
@onready var _finish: FinishCard = $Overlay/FinishCard
@onready var _tuning: TuningPanel = $Overlay/Tuning


func _ready() -> void:
	add_child(level)
	move_child(level, 0)
	var from := level.start_place()
	_who.place(from)
	_camera.look(from.basis.get_euler().y)
	level.finished.connect(_on_finished)
	level.stars_changed.connect(_on_stars_changed)
	_hud.show_stars(0, level.stars)
	_hud.show_hint(level.hint)
	_who.fell.connect(func() -> void: falls += 1)
	if level is Room:
		_hud.go_on_foot()
		_player.echoes = level.echoes
	_pause.list_keys(_player.keys())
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
	if level is Room:
		var use := "Put down" if _who.held else "Pick up" if _who.within_reach() else ""
		_hud.show_hands(use, "" if not level.echoes else "Back to your echo" if _who.left else "Leave an echo")
	else:
		_hud.show_run(time, falls)


func _on_stars_changed() -> void:
	_hud.show_stars(level.got, level.stars)
	if level.got == level.stars:
		_hud.show_hint("The way out is open")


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
	_who.float_up()
	var best := entry != null and Settings.offer_time(entry.id(), time)
	_finish.open(time, best, -1 if level is Room else falls, Game.CATALOG.after(entry) if entry else null)


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed(&"pause"):
		_set_paused(true)
	elif event.is_action_pressed(&"back_to_start"):
		_who.fell_out()
	elif OS.is_debug_build() and event.is_action_pressed(&"tune"):
		_tuning.visible = not _tuning.visible
		if _tuning.visible:
			_player.let_go()
		else:
			_player.take_hold()
	else:
		return
	get_viewport().set_input_as_handled()
