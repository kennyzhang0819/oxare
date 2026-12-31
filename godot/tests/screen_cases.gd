extends RefCounted
# The way through the game: title, level select, a level played, paused, fallen from, finished and left. The screens share
# the window and stop the clock, so this runs with nothing else going.

const _FILE := "user://oxare_check.cfg"

var run: SceneTree

var _wrong := PackedStringArray()


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	return [["screens", screens, {}, true]]


func _check(ok: bool, what: String) -> void:
	if not ok:
		_wrong.append(what)


func _settled() -> void:
	await run.process_frame
	while Game._busy:
		await run.process_frame


func _press(button: Button) -> void:
	_check(button.is_visible_in_tree(), "%s is not there to press" % button.name)
	button.pressed.emit()
	await _settled()


func _act(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	run.root.push_input(event)
	await _settled()


func _steps(n: int) -> void:
	for i in n:
		await run.physics_frame


func screens() -> void:
	DirAccess.remove_absolute(_FILE)
	var usual: String = Settings.path
	var kept: ConfigFile = Settings._file
	Settings.path = _FILE
	Settings._file = ConfigFile.new()

	Game.show_menu()
	await _settled()
	var menu: Menu = run.current_scene
	_check(menu.get_node(^"%Home").visible and menu.get_node(^"%Continue").text == "PLAY", "the title does not offer to play")
	await _press(menu.get_node(^"%ToOptions"))
	_check(menu.get_node(^"%Options").visible, "the options do not open")
	await _press(menu.get_node(^"%OptionsBack"))
	await _press(menu.get_node(^"%ToLevels"))
	var cards := menu.get_node(^"%Levels/%Cards").get_children()
	_check(cards.size() == Game.CATALOG.shown()[0].shown().size(), "%d cards" % cards.size())

	# A room, on foot.
	await _press(cards[0])
	var play: Play = run.current_scene
	await _steps(150)
	var from := play._who.global_position
	_check(not play._hud.get_node(^"Run").visible and play._hud._title.text == play.entry.title, "a room shows the clock, or not its name")
	Input.action_press(&"move_forward")
	await _steps(60)
	Input.action_release(&"move_forward")
	_check(play._who.global_position.z < from.z - 2, "the hero does not run")
	await _steps(30)
	await _act(&"jump")
	await _steps(12)
	_check(play._who.global_position.y > 0.5, "the hero does not jump")
	await _steps(120)

	await _act(&"pause")
	_check(run.paused and play._pause.visible, "it does not pause")
	var stopped := play.time
	await _steps(20)
	_check(play.time == stopped, "the clock runs while paused")
	await _act(&"pause")
	_check(not run.paused and not play._pause.visible, "it does not resume")

	await _act(&"back_to_start")
	await _steps(60)
	_check(play._who.global_position.distance_to(from) < 0.1, "it does not go back to the start")

	var out: Halo = play.level.find_children("*", "Halo", true, false)[0]
	_check(not out.is_open(), "the way out is open before the stars are collected")
	for star: Star in play.level.find_children("*", "Star", true, false):
		star.collect()
	await _steps(4)
	_check(out.is_open() and play._hud._pips.got == play.level.stars, "the stars do not open the way out")
	(play._who as Hero).place(Transform3D(Basis.IDENTITY, out.global_position))
	await _steps(10)
	_check(play._finish.visible, "the way out does not finish it")
	_check(Settings.best_time(play.entry.id()) == play.time, "the time is not remembered")
	await _press(play._finish.get_node(^"%Next"))
	play = run.current_scene
	_check(play.entry == Game.CATALOG.shown()[0].shown()[1], "next is not the next level")

	# And a level for the ball.
	Game.play("res://levels/first_light/01_spark.tscn")
	await _settled()
	play = run.current_scene
	await _steps(150)
	from = play._who.global_position
	Input.action_press(&"roll_forward")
	Input.action_press(&"steer_right")
	await _steps(120)
	Input.action_release(&"roll_forward")
	Input.action_release(&"steer_right")
	_check(play._who.global_position.distance_to(from) > 1, "the throttle does not roll the ball")
	_check(is_equal_approx(play._camera.heading, play.level.start_place().basis.get_euler().y - Settings.turn_speed), "steering right for a second turned the view to %.3f" % play._camera.heading)
	# Shot off to its right by a speed pad, the ball is looked at the way it went.
	(play._who as Ball).boosted.emit(Vector3(cos(play._camera.heading), 0, -sin(play._camera.heading)))
	var before: float = play._camera.heading
	await _steps(90)
	_check(absf(play._camera.heading - before + PI / 2) < 0.02, "the view does not swing round after a boost")
	await _act(&"back_to_start")
	await _steps(120)
	_check(play.falls == 1 and play._who.global_position.distance_to(from) < 0.1, "the ball does not go back to the start")

	await _act(&"pause")
	await _press(play._pause.get_node(^"%Levels"))
	menu = run.current_scene as Menu
	_check(menu != null and menu.get_node(^"%Levels").visible and not run.paused, "leaving does not lead back to the levels")
	_check(menu != null and menu.get_node(^"%Continue").text == "CONTINUE", "the title does not offer to go on")

	run.unload_current_scene()
	Settings.path = usual
	Settings._file = kept
	DirAccess.remove_absolute(_FILE)
	run.result("screens", _wrong.is_empty(), ", ".join(_wrong) if _wrong else "title, levels, a room on foot, pause, finish, next, the ball, leave")
