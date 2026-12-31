extends Node
# Takes every level's picture for the level select: run this scene (F6), or
#   godot --path godot res://tools/take_level_pictures.tscn -- 04 neo
# for only the levels with one of those in their id. Each is seen by its own Picture camera and saved beside the level.

# One with stars is taken twice, as it is found and with all of them collected.

# Drawn at twice the size it is saved at.
const _SAVED := Vector2i(640, 400)
# How long a level is left to itself first, for its sky and weather to settle.
const _FRAMES := 24
# Seconds until light has got everywhere from its stars.
const _WAKES := 5.0

@onready var _view: SubViewport = $View


func _ready() -> void:
	Settings.quality = Quality.HIGH
	Settings.changed.emit()
	_view.size = _SAVED * 2
	var only := OS.get_cmdline_user_args()
	for world in Game.CATALOG.worlds:
		for entry in world.levels:
			if only.is_empty() or Array(only).any(func(part: String) -> bool: return part in entry.id()):
				await _take(entry)
	get_tree().quit()


func _take(entry: LevelEntry) -> void:
	var level: Level = load(entry.scene).instantiate()
	$View/World.style = level.look()
	_view.add_child(level)
	# A room is seen with the hero at its start.
	var hero: Figure
	if level is Room:
		hero = Figure.new()
		level.add_child(hero)
		hero.transform = level.start_place()
		for i in 60:
			hero.move(1.0 / 60)
	var camera: Camera3D = level.get_node_or_null(^"Picture")
	if camera:
		camera.make_current()
		await _shoot(entry.picture_path())
		if level.stars:
			for star: Star in level.find_children("*", "Star", true, false):
				star.collect()
			RenderingServer.render_loop_enabled = false
			await get_tree().create_timer(_WAKES).timeout
			RenderingServer.render_loop_enabled = true
			await _shoot(entry.picture_path(true))
	else:
		push_warning("%s has no camera named Picture" % entry.id())
	level.free()


func _shoot(path: String) -> void:
	for i in _FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := _view.get_texture().get_image()
	picture.resize(_SAVED.x, _SAVED.y, Image.INTERPOLATE_LANCZOS)
	print("%s: %s" % [path.trim_prefix("res://levels/"), error_string(picture.save_webp(path, true, 0.85))])
