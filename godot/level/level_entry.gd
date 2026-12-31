@tool
class_name LevelEntry
extends Resource
# A level as the level select lists it.

@export var title := ""
@export_file("*.tscn") var scene := ""
## Left off the level select; still there to open and play from the editor.
@export var hidden := false


# What its best time is remembered by: "classic/04_tubes".
func id() -> String:
	return _path().trim_prefix("res://levels/").get_basename()


# Its picture on the card, which tools/take_level_pictures.tscn makes, or null: as it is found, or with its stars collected.
func picture(lit := false) -> Texture2D:
	for path: String in [picture_path(lit), picture_path()]:
		if ResourceLoader.exists(path):
			return load(path)
	return null


func picture_path(lit := false) -> String:
	return _path().get_basename() + ("_lit" if lit else "") + ".webp"


func _path() -> String:
	return ResourceUID.ensure_path(scene)
