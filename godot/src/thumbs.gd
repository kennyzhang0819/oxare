class_name Thumbs
# Pictures of the levels for the menu cards, and of each kind of piece for the editor's add buttons, taken by a camera
# of their own from the same scenes the game draws. Level pictures are kept as files the web version shares.

const SIZE := Vector2i(360, 225)
const PIECE_SIZE := Vector2i(112, 84)
# What a level without a frame of its own is pictured by: its first piece of the earliest kind here.
const FEATURED := ["gate", "tube", "rails", "bean", "seesaw", "jump", "ramp", "plank", "bridge", "kicker", "spinner", "crate", "curve", "goal"]
# Their track guides would be most of the picture, so these are shown as they look in play.
const PLAIN := ["bean", "stool", "sliding kicker"]

# Per level id: the key its saved picture was taken from (Levels.thumb_key) and, after a dot, when.
static var _index := {}
static var _made := {}
static var _pieces := {}
static var _busy := false


static func dir() -> String:
	if Levels.can_save():
		return ProjectSettings.globalize_path("res://").path_join("../public/thumbs").simplify_path()
	return "res://thumbs"


static func refresh() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir().path_join("index.json"))) if FileAccess.file_exists(dir().path_join("index.json")) else null
	_index = raw if raw is Dictionary else {}


# The level's picture with its corners rounded by `r` of the picture's own pixels. Shows its saved file while that
# still matches; else it is taken now, and `on` is handed it a moment later.
static func show(on: Callable, level: Dictionary, r: int) -> void:
	var key := Levels.thumb_key(level)
	var id := "%s %s %d" % [level.id, _index.get(level.id, key), r]
	if not _made.has(id):
		var img: Image
		if _index.get(level.id, "").get_slice(".", 0) == key:
			img = Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(dir().path_join(level.id + ".png"))) != OK:
				img = null
		if img == null:
			img = await take(level)
		_round(img, r)
		img.generate_mipmaps()
		_made[id] = ImageTexture.create_from_image(img)
	if on.is_valid():
		on.call(_made[id])


static func _round(img: Image, r: int) -> void:
	img.convert(Image.FORMAT_RGBA8)
	var s := img.get_size()
	for y in r:
		for x in r:
			var a := clampf(r + 0.5 - Vector2(r - x - 0.5, r - y - 0.5).length(), 0, 1)
			for q: Vector2i in [Vector2i(x, y), Vector2i(s.x - 1 - x, y), Vector2i(x, s.y - 1 - y), Vector2i(s.x - 1 - x, s.y - 1 - y)]:
				img.set_pixelv(q, Color(img.get_pixelv(q), a))


# Takes the level's picture afresh and saves it. Returns what went wrong, or "".
static func save(level: Dictionary) -> String:
	var img := await take(level)
	var err := DirAccess.make_dir_recursive_absolute(dir())
	if err == OK:
		err = img.save_png(dir().path_join(level.id + ".png"))
	if err != OK:
		return error_string(err)
	refresh()
	_index[level.id] = "%s.%s" % [Levels.thumb_key(level), _base36(int(Time.get_unix_time_from_system() * 1000))]
	return _write_index()


static func remove(id: String) -> void:
	refresh()
	if FileAccess.file_exists(dir().path_join(id + ".png")):
		DirAccess.remove_absolute(dir().path_join(id + ".png"))
	if _index.erase(id):
		_write_index()


static func _write_index() -> String:
	var ids := _index.keys()
	ids.sort()
	var lines := PackedStringArray()
	for id: String in ids:
		lines.push_back('  "%s": "%s"' % [id, _index[id]])
	var file := FileAccess.open(dir().path_join("index.json"), FileAccess.WRITE)
	if file == null:
		return error_string(FileAccess.get_open_error())
	file.store_string("{\n%s\n}\n" % ",\n".join(lines))
	return ""


static func _base36(n: int) -> String:
	var out := ""
	while n > 0:
		out = "0123456789abcdefghijklmnopqrstuvwxyz"[n % 36] + out
		n /= 36
	return out


# --- Taking them ---

# A picture of the level: its own `thumb` frame if it has one, else a close shot of its most telling piece.
static func take(level: Dictionary) -> Image:
	await _turn()
	var stage := Stage.new()
	stage.show_level(level)
	var centre: Vector3
	var r: float
	var yaw := 0.0
	if level.has("thumb"):
		var t: Dictionary = level.thumb
		centre = Vector3(t.x, t.y, t.z)
		r = t.r
		yaw = t.get("yaw", 0.0)
	else:
		var of: Node3D = stage
		for type: String in FEATURED:
			var i: int = level.pieces.find_custom(func(p: Dictionary) -> bool: return p.type == type)
			if i >= 0:
				of = stage.pieces[i]
				break
		var box := bounds(of)
		# A goal's beam would otherwise set the framing.
		box.size.y = minf(box.size.y, 6)
		centre = box.get_center()
		r = maxf(3.5, box.size.length() / 2)
	var view := Vector3(0.55, 0.75, 1).normalized().rotated(Vector3.UP, deg_to_rad(yaw))
	return await _shoot(stage, SIZE, Color("9cc8f2"), 40, centre + view * r * 2.1, centre)


# Hands `on` the name and picture of every kind of piece and every variant, one a frame the first time.
static func pieces(on: Callable) -> void:
	var kinds: Array[Array] = []
	for type in Level.PIECE_TYPES:
		kinds.append([type, Level.new_piece(type)])
	for v: Dictionary in Level.PIECE_VARIANTS:
		kinds.append([v.name, variant(v)])
	for k in kinds:
		if not _pieces.has(k[0]):
			await _turn()
			var stage := Stage.new()
			stage.show_level({"pieces": [k[1]]}, not k[0] in PLAIN)
			var box := bounds(stage)
			if k[0] == "goal":
				box.size.y = minf(box.size.y, 2.5)
			if k[0] == "magnet":
				# Frame the body, not its aura.
				var m := Level.MAGNET_R
				box = AABB(Vector3(-m, box.position.y, -m), Vector3(2 * m, box.size.y, 2 * m))
			var centre := box.get_center()
			var r := maxf(0.8, box.size.length() / 2)
			var img := await _shoot(stage, PIECE_SIZE, Color("d6e6f5"), 35, centre + Vector3(1, 0.75, 1.15).normalized() * r * 2.9, centre)
			_round(img, 10)
			_pieces[k[0]] = ImageTexture.create_from_image(img)
		if not on.is_valid():
			return
		on.call(k[0], _pieces[k[0]])


static func variant(v: Dictionary) -> Dictionary:
	var p := Level.new_piece(v.base)
	p.merge(v.set, true)
	return p


static func bounds(of: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m: MeshInstance3D in of.find_children("*", "MeshInstance3D", true, false):
		var at := m.transform
		var up := m.get_parent()
		while up is Node3D:
			at = up.transform * at
			up = up.get_parent()
		var box := at * m.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


# Pictures are taken one at a time, however many are asked for at once.
static func _turn() -> void:
	while _busy:
		await _tree().process_frame
	_busy = true


static func _tree() -> SceneTree:
	return Engine.get_main_loop()


static func _shoot(stage: Stage, size: Vector2i, back: Color, fov: float, eye: Vector3, at: Vector3) -> Image:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.add_child(Scenery.studio(back))
	view.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = fov
	camera.near = 0.1
	camera.far = 2000
	camera.transform = Transform3D(Basis.looking_at(at - eye), eye)
	view.add_child(camera)
	_tree().root.add_child(view)
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	view.queue_free()
	_busy = false
	return img
