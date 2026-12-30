extends Node
# Takes every level's picture for the level select: run this scene (F6), or
#   godot --path godot res://tools/take_level_pictures.tscn -- 04 neo
# for only the levels with one of those in their id. Each is seen by its own Picture camera and saved beside the level.

# Drawn at twice the size it is saved at.
const _SAVED := Vector2i(640, 400)
# How long a level is left to itself first, for its sky and weather to settle.
const _FRAMES := 24

@onready var _view: SubViewport = $View
@onready var _world: Surroundings = $View/World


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
	_view.add_child(level)
	_world.style = level.style
	var camera: Camera3D = level.get_node_or_null(^"Picture")
	if camera:
		camera.make_current()
		for i in _FRAMES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := _view.get_texture().get_image()
		picture.resize(_SAVED.x, _SAVED.y, Image.INTERPOLATE_LANCZOS)
		print("%s: %s" % [entry.id(), error_string(picture.save_webp(entry.picture_path(), true, 0.85))])
	else:
		push_warning("%s has no camera named Picture" % entry.id())
	level.free()
