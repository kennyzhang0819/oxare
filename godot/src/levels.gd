class_name Levels
extends RefCounted
# The level files. Run from the project folder they are ../src/levels, the same files the web version
# plays and saves; an exported build carries its own copy (addons/oxare_export).

static var list: Array[Dictionary] = []
# What stopped a file loading, for the menu to show.
static var errors: Array[String] = []


# Saving, deleting and duplicating need the project folder: an exported build can't.
static func can_save() -> bool:
	return OS.has_feature("editor")


static func dir() -> String:
	if can_save():
		return ProjectSettings.globalize_path("res://").path_join("../src/levels").simplify_path()
	return "res://levels"


static func path_of(id: String) -> String:
	return dir().path_join(id + ".json")


# Reads every level file fresh, in file-name order.
static func refresh() -> void:
	list.clear()
	errors.clear()
	var files := Array(DirAccess.get_files_at(dir())).filter(func(f: String) -> bool: return f.ends_with(".json"))
	files.sort()
	for f: String in files:
		var level := Level.validate(JSON.parse_string(FileAccess.get_file_as_string(dir().path_join(f))), errors)
		if not level.is_empty():
			list.append(level)
	if files.is_empty():
		errors.append("No level files in %s" % dir())


static func index_of(id: String) -> int:
	return list.find_custom(func(l: Dictionary) -> bool: return l.id == id)


# A number as the web version writes it: no trailing .0, and no more digits than it needs.
static func num(v: float) -> String:
	if v == floorf(v) and absf(v) < 1e15:
		return str(int(v))
	for d in range(1, 17):
		var s := String.num(v, d)
		if s.to_float() == v:
			return s
	return String.num(v, 17)


static func json(v: Variant, gap := "") -> String:
	if v is Dictionary:
		var parts := PackedStringArray()
		for k: String in v:
			parts.push_back('"%s":%s%s' % [k, gap, json(v[k], gap)])
		return "{%s}" % ("," + gap).join(parts)
	if v is Array:
		var parts := PackedStringArray()
		for q: Variant in v:
			parts.push_back(json(q, gap))
		return "[%s]" % ("," + gap).join(parts)
	if v is float or v is int:
		return num(v)
	return JSON.stringify(v)


# The level as its file holds it, one piece per line, so a save is a readable diff.
static func text_of(level: Dictionary) -> String:
	var out := '{\n  "id": %s,\n  "name": %s,\n' % [JSON.stringify(level.id), JSON.stringify(level.name)]
	if level.get("hidden", false):
		out += '  "hidden": true,\n'
	if level.has("world") and level.world != "classic":
		out += '  "world": %s,\n' % JSON.stringify(level.world)
	if level.has("thumb"):
		out += '  "thumb": %s,\n' % json(level.thumb, " ")
	var lines := PackedStringArray()
	for p: Dictionary in level.pieces:
		lines.push_back("    " + json(p, " "))
	return out + '  "pieces": [\n%s\n  ]\n}\n' % ",\n".join(lines)


# Writes the level's file, replacing the level with that id. Returns what went wrong, or "".
static func save(level: Dictionary) -> String:
	if not can_save():
		return "Saving levels only works when running from the project folder"
	if RegEx.create_from_string("^[a-z0-9-]+$").search(level.id) == null:
		return "level id must be lowercase letters, digits and dashes"
	var file := FileAccess.open(path_of(level.id), FileAccess.WRITE)
	if file == null:
		return error_string(FileAccess.get_open_error())
	file.store_string(text_of(level))
	return ""


static func remove(id: String) -> String:
	if not can_save():
		return "Deleting levels only works when running from the project folder"
	var err := DirAccess.remove_absolute(path_of(id))
	return "" if err == OK else error_string(err)


# What a level's picture depends on: its pieces and framing, not its name or visibility.
static func thumb_key(level: Dictionary) -> String:
	var h := 0x811c9dc5
	for c in ('{"thumb":%s,"pieces":%s}' % [json(level.get("thumb")), json(level.pieces)]).to_utf8_buffer():
		h = ((h ^ c) * 0x01000193) & 0xffffffff
	return "%08x" % h
