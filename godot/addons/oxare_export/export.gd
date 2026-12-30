@tool
extends EditorExportPlugin
# Puts the levels and their pictures where Levels.dir() and Thumbs.dir() look for them in an exported build.

const FOLDERS := {"../src/levels": "res://levels", "../public/thumbs": "res://thumbs"}


func _get_name() -> String:
	return "OxareLevels"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	for from: String in FOLDERS:
		var dir := ProjectSettings.globalize_path("res://").path_join(from).simplify_path()
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() in ["json", "png"]:
				add_file(FOLDERS[from].path_join(f), FileAccess.get_file_as_bytes(dir.path_join(f)), false)
