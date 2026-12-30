class_name Loading
extends Node
# The boot screen: does the slow one-off work (textures, shaders, a first level) up front, so the menu and the first
# level start without a hitch. Also the plain splash that covers a switch to a level or the editor.

signal done

var _bar := Panel.new()
var _fill := Panel.new()
var _status := Ui.label("Loading", 20, &"body", Color(Ui.INK, 0.75))


func _init(booting: bool) -> void:
	var over := Ui.over(self, 10)
	var g := Gradient.new()
	g.colors = [Color("5fa8ff"), Color("dff1ff")]
	var sky := GradientTexture2D.new()
	sky.gradient = g
	sky.fill_from = Vector2(0, 0)
	sky.fill_to = Vector2(0, 1)
	var back := TextureRect.new()
	back.texture = sky
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	over.add_child(Ui.cover(back, false))
	_bar.custom_minimum_size = Vector2(420, 14)
	_bar.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_bar.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.5), 7))
	_fill.add_theme_stylebox_override("panel", Ui.box(Ui.NAVY, 7))
	_fill.size = Vector2(0, 14)
	_bar.add_child(_fill)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over.add_child(Ui.centre(Ui.column([_bar, _status], 22)))
	if booting:
		_boot.call_deferred()
	else:
		_fill.size.x = 168


func _process(_delta: float) -> void:
	if _fill.size.x == 168:
		# Back and forth while nothing says how far along it is.
		_fill.position.x = lerpf(-168, 420, smoothstep(0, 1, pingpong(Time.get_ticks_msec() / 1000.0, 1)))


func _step(share: float, text: String) -> void:
	_status.text = text
	create_tween().tween_property(_fill, "size:x", 420 * share, 0.15)
	await get_tree().process_frame
	await get_tree().process_frame


func _boot() -> void:
	await _step(0.1, "Painting textures")
	for key: StringName in [&"platform", &"edge", &"panel", &"pillar", &"crate", &"barrier_panel", &"cube_face", &"pad_top", &"ball"]:
		Mats.of(key)
	await _step(0.35, "Compiling shaders")
	Levels.refresh()
	Thumbs.refresh()
	# A real frame of a real level, drawn behind this screen.
	var scene: Play
	if not Levels.list.is_empty():
		scene = Play.new(Levels.list[0])
		scene.process_mode = PROCESS_MODE_DISABLED
		get_parent().add_child(scene)
		scene.show_hud(false)
	await _step(0.7, "Building the first level")
	await _step(1, "Ready")
	if scene:
		scene.queue_free()
	done.emit()
