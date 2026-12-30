extends SceneTree
# Brings levels made in the web version over as scenes. From the repo root, all of them or only the named ones:
#   godot --headless --path godot --script res://tools/import_web_levels.gd -- 01 n01
# It overwrites their scenes in levels/, changes made in Godot included but for the style, and adds new ones to
# levels/catalog.tres.

const FROM := "res://../src/levels"
const TO := "res://levels"
const CATALOG := "res://levels/catalog.tres"
const WORLDS := {"classic": ["Classic", "C"], "neo": ["Neo", "N"], "workshop": ["Workshop", "W"]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var catalog: LevelCatalog = load(CATALOG) if ResourceLoader.exists(CATALOG) else LevelCatalog.new()
	for id: String in WORLDS:
		if not catalog.worlds.any(func(w: LevelWorld) -> bool: return w.title == WORLDS[id][0]):
			var w := LevelWorld.new()
			w.title = WORLDS[id][0]
			w.tag = WORLDS[id][1]
			catalog.worlds.append(w)
	var only := OS.get_cmdline_user_args()
	var dir := ProjectSettings.globalize_path("res://").path_join("../src/levels").simplify_path()
	var files := Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".json") and (only.is_empty() or f.get_basename() in only))
	files.sort()
	for f: String in files:
		_bring(JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f))), catalog)
	ResourceSaver.save(catalog, CATALOG)
	quit()


func _bring(data: Dictionary, catalog: LevelCatalog) -> void:
	var world: String = data.get("world", "classic")
	var number: String = data.id.lstrip("abcdefghijklmnopqrstuvwxyz")
	var path := TO.path_join(world).path_join("%s_%s.tscn" % [number, data.name.to_snake_case().validate_filename()])
	var made := WebLevel.new(data)
	# Into the tree for its pieces to take shape, but not to weld its floor and start.
	made.level.set_script(null)
	root.add_child(made.level)
	made.add_camera(data)
	made.level.set_script(load("res://level/level.gd"))
	if ResourceLoader.exists(path):
		# It keeps the look it was given here.
		var old: Node = (load(path) as PackedScene).instantiate()
		made.level.style = old.style
		old.free()
	var scene := PackedScene.new()
	scene.pack(made.level)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err := ResourceSaver.save(scene, path)
	print("%s -> %s%s" % [data.id, path, "" if err == OK else ": " + error_string(err)])
	made.level.free()
	if catalog.entry_for(path) == null:
		var entry := LevelEntry.new()
		entry.title = data.name
		entry.scene = path
		entry.hidden = data.get("hidden", false)
		for w in catalog.worlds:
			if w.title == WORLDS[world][0]:
				w.levels.append(entry)
