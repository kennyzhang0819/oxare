@tool
extends EditorPlugin
# What building levels in Godot's editor needs on top of it: handles to size pieces by and, under Project > Tools, a new
# level and fresh pictures for the level select.

const _NEW := "New Level"
const _PICTURES := "Take Level Pictures"
const _CATALOG := "res://levels/catalog.tres"

var _handles := preload("res://addons/level_tools/size_handles.gd").new()


func _enter_tree() -> void:
	_handles.undo = get_undo_redo()
	add_node_3d_gizmo_plugin(_handles)
	add_tool_menu_item(_NEW, _new_level)
	add_tool_menu_item(_PICTURES, func() -> void: EditorInterface.play_custom_scene("res://tools/take_level_pictures.tscn"))


func _exit_tree() -> void:
	remove_node_3d_gizmo_plugin(_handles)
	remove_tool_menu_item(_NEW)
	remove_tool_menu_item(_PICTURES)


# Goes at the end of the catalog's last world, from where it can be moved in the inspector.
func _new_level() -> void:
	var catalog: LevelCatalog = load(_CATALOG)
	var world: LevelWorld = catalog.worlds[-1]
	var folder := "res://levels/%s" % world.title.to_snake_case()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var n := 1
	while ResourceLoader.exists("%s/%02d_level.tscn" % [folder, n]):
		n += 1
	var path := "%s/%02d_level.tscn" % [folder, n]
	var template: PackedScene = load("res://level/new_level.tscn")
	ResourceSaver.save(template.duplicate(), path)
	var entry := LevelEntry.new()
	entry.title = "Level %d" % n
	entry.scene = path
	world.levels.append(entry)
	ResourceSaver.save(catalog, _CATALOG)
	EditorInterface.get_resource_filesystem().scan()
	EditorInterface.open_scene_from_path(path)
