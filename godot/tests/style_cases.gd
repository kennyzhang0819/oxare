extends RefCounted
# The ball can be told from what it rolls on, obstacles from what is there to use, and every level in the catalog has its
# files.

const CATALOG: LevelCatalog = preload("res://levels/catalog.tres")

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	return [["catalog", catalog], ["ball stands out", stands_out], ["dark or lit", dark_or_lit]]


# How far apart they are in OKLab, where 0.1 is told apart at a glance.
func stands_out() -> void:
	var worn: Surroundings = (load("res://world/world.tscn") as PackedScene).instantiate()
	var look := worn.style
	worn.free()
	var ball := _far(look.ball, look.deck)
	var band := _far(look.ball, look.ball_groove)
	run.result("ball stands out", ball >= 0.2 and band >= 0.4, "ball %.2f from the deck, its band %.2f from it" % [ball, band])


# An obstacle is dark metal and nothing else; what the ball can use has light in it.
func dark_or_lit() -> void:
	var wrong := PackedStringArray()
	for dir: String in ["obstacles", "interactables", "launchers"]:
		for file in ResourceLoader.list_directory("res://pieces/" + dir):
			# Parts the gate makes for itself.
			if file.get_extension() != "tscn" or file in ["gate_cube.tscn", "gate_link.tscn"]:
				continue
			var p: Node = (load("res://pieces/%s/%s" % [dir, file]) as PackedScene).instantiate()
			run.root.add_child(p)
			var lit := false
			for v: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
				for i in v.mesh.get_surface_count():
					lit = lit or v.mesh.surface_get_material(i) not in [Paint.BLACK, Paint.IRON]
			p.free()
			if lit == (dir == "obstacles"):
				wrong.append(file)
	run.result("dark or lit", wrong.is_empty(), "every obstacle dark, all else lit" if wrong.is_empty() else "not " + ", ".join(wrong))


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
