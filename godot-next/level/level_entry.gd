@tool
class_name LevelEntry
extends Resource
# A level as the level select lists it.

@export var title := ""
@export_file("*.tscn") var scene := ""
## Its picture on the card. Project > Tools > Take Level Pictures makes these.
@export var picture: Texture2D
## Left off the level select; still there to open and play from the editor.
@export var hidden := false


# What its best time is remembered by.
func id() -> String:
	return ResourceUID.ensure_path(scene).get_file().get_basename()
