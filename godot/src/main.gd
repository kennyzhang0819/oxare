class_name Main
extends Node
# Switches between the game's screens. Each is a node owning all it shows, freed when the next takes over.

var _screen: Node
var _splash: Loading
var _admin := false


func _ready() -> void:
	Ui.set_up(get_window())
	Tuning.load_saved()
	if Settings.read("game", "fullscreen", false):
		Options.set_fullscreen(true)
	_splash = Loading.new(true)
	_splash.done.connect(func() -> void:
		_show(Menu.new(false))
		_wire_menu()
		_unsplash())
	add_child(_splash)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_F11:
		Options.set_fullscreen(not Options.is_fullscreen())


func _show(next: Node) -> void:
	if _screen:
		# Out of the tree at once: it lets go of the mouse as it leaves, before the next one takes it.
		remove_child(_screen)
		_screen.queue_free()
	_screen = next
	add_child(next)


# A level or the editor takes a moment to build: a splash is up first, so the click shows at once.
func _show_slowly(make: Callable) -> void:
	if _splash:
		return
	_splash = Loading.new(false)
	add_child(_splash)
	await get_tree().process_frame
	await get_tree().process_frame
	_show(make.call())
	await get_tree().process_frame
	await get_tree().process_frame
	_unsplash()


func _unsplash() -> void:
	_splash.queue_free()
	_splash = null


# The menu always reads the level files fresh first.
func _menu(at_levels := false) -> void:
	Levels.refresh()
	Thumbs.refresh()
	_show(Menu.new(_admin, at_levels))
	_wire_menu()


func _wire_menu() -> void:
	var m: Menu = _screen
	m.play.connect(_play)
	m.edit.connect(_edit)
	m.toggle_admin.connect(func() -> void:
		_admin = not _admin
		_menu())


func _play(i: int) -> void:
	var level := Levels.list[i]
	# Next is the next level in the same world; a player's skips hidden ones, the admin panel's does not.
	var next := -1
	for k in range(i + 1, Levels.list.size()):
		var l := Levels.list[k]
		if Level.world_of(l) == Level.world_of(level) and (_admin or not l.get("hidden", false)):
			next = k
			break
	_show_slowly(func() -> Node:
		var p := Play.new(level, {}, _admin, next >= 0)
		p.left.connect(_menu.bind(true))
		p.again.connect(_play.bind(i))
		p.onward.connect(_play.bind(next))
		return p)


func _edit(level: Dictionary) -> void:
	_show_slowly(func() -> Node:
		var e := Editor.new(level)
		e.left.connect(_menu.bind(true))
		e.play.connect(_try_out)
		return e)


# Plays the level as it is in the editor, and goes back there after.
func _try_out(level: Dictionary, from: Dictionary) -> void:
	_show_slowly(func() -> Node:
		var p := Play.new(level, from, true)
		p.left.connect(_edit.bind(level))
		p.again.connect(_edit.bind(level))
		return p)
