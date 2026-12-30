extends RefCounted
# Every style can be read by the player, and every level in the catalog has its files.

const CATALOG: LevelCatalog = preload("res://levels/catalog.tres")
# How far apart two colours must be to be told apart at a glance, in OKLab.
const _APART := 0.12

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	var out: Array[Array] = [["catalog", catalog]]
	for style in Style.all():
		out.append(["style " + style.resource_path.get_file().get_basename(), readable.bind(style)])
	return out


# What launches, what is dangerous and what can be shoved are three colours, and the ball stands out from the deck.
func readable(style: Style) -> void:
	var lights := [style.loose, style.launch, style.danger]
	var least := INF
	for i in 3:
		for j in i:
			least = minf(least, _far(lights[i], lights[j]))
	var ball := maxf(_far(style.ball, style.deck), _far(style.ball_light, style.deck))
	run.result("style " + style.title, style.title != "" and least >= _APART and ball >= 1.5 * _APART, "lights %.2f apart, ball %.2f from the deck" % [least, ball])


static func _far(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


static func _lab(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	var a := pow(0.4122 * l.r + 0.5363 * l.g + 0.0515 * l.b, 1.0 / 3)
	var b := pow(0.2119 * l.r + 0.6807 * l.g + 0.1074 * l.b, 1.0 / 3)
	var d := pow(0.0883 * l.r + 0.2817 * l.g + 0.6300 * l.b, 1.0 / 3)
	return Vector3(0.2105 * a + 0.7936 * b - 0.0041 * d, 1.9780 * a - 2.4286 * b + 0.4506 * d, 0.0259 * a + 0.7828 * b - 0.8087 * d)


# Every level in it is there with its picture, and every level there is in it.
func catalog() -> void:
	var wrong := PackedStringArray()
	var listed := {}
	for world in CATALOG.worlds:
		for entry in world.levels:
			listed[ResourceUID.ensure_path(entry.scene)] = true
			if not ResourceLoader.exists(entry.scene):
				wrong.append("no " + entry.scene)
			elif entry.picture() == null and not entry.hidden:
				wrong.append("no picture of " + entry.title)
	for folder in DirAccess.get_directories_at("res://levels"):
		for file in DirAccess.get_files_at("res://levels/" + folder):
			var path := "res://levels/%s/%s" % [folder, file]
			if file.get_extension() == "tscn" and not listed.has(path):
				wrong.append(path + " is not in the catalog")
	run.result("catalog", wrong.is_empty(), "%d levels%s" % [listed.size(), ", ".join(wrong)])
