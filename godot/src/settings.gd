class_name Settings
extends RefCounted
# What the game remembers between runs: best times, the player's settings, the editor's. One small file in user://.

const PATH := "user://oxare.cfg"

static var _file: ConfigFile


static func _open() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(PATH)
	return _file


static func read(section: String, key: String, fallback: Variant) -> Variant:
	return _open().get_value(section, key) if _open().has_section_key(section, key) else fallback


# A null value forgets the key.
static func write(section: String, key: String, value: Variant) -> void:
	_open().set_value(section, key, value)
	_file.save(PATH)
