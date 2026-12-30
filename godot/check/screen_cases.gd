extends RefCounted
# Checks on what is drawn and on the editor, run by check.gd beside the physics. Nothing is rendered: they build the
# real scenes and screens and look at what came out.

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner
	# Stands in for the add buttons' pictures, which need a renderer to take.
	var dot := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))
	for kind in _kinds():
		Thumbs._pieces[kind[0]] = dot


func say(name: String, ok: bool, detail: String) -> void:
	run.result(name, ok, detail)


func all() -> Array[Array]:
	var out: Array[Array] = [["editor blank", blank], ["editor turn", turns]]
	for l in Levels.list:
		out.append(["draws " + l.id, draws.bind(l)])
		out.append(["editor paths " + l.id, paths.bind(l)])
	for kind in _kinds():
		out.append(["editor " + kind[0], inspects.bind(kind[0], kind[1])])
	return out


# Every kind of piece, variants included, as [name, piece].
static func _kinds() -> Array[Array]:
	var out: Array[Array] = []
	for type in Level.PIECE_TYPES:
		out.append([type, Level.new_piece(type)])
	for v: Dictionary in Level.PIECE_VARIANTS:
		out.append([v.name, Thumbs.variant(v)])
	var mover := Level.new_piece("slab")
	mover.move = Level.new_move()
	out.append(["moving slab", mover])
	return out


# Every piece draws something, and has a drawn part for each body the physics poses, standing where that body starts.
func draws(l: Dictionary) -> void:
	var stage := Stage.new()
	stage.show_level(l)
	run.root.add_child(stage)
	var sim := Sim.new(l)
	stage.pose(sim, 1)
	var wrong := PackedStringArray()
	for n in stage.pieces:
		if n.piece.type != "hole" and n.find_children("*", "MeshInstance3D", true, false).is_empty():
			wrong.push_back("%s %d draws nothing" % [n.piece.type, n.index])
	for i: int in sim.bridges:
		if stage.pieces[i].parts.size() != sim.bridges[i].size():
			wrong.push_back("%s %d has %d parts for %d bodies" % [l.pieces[i].type, i, stage.pieces[i].parts.size(), sim.bridges[i].size()])
	var fresh := Stage.new()
	fresh.show_level(l)
	run.root.add_child(fresh)
	for p in sim.planks:
		if sim.riders.has(p.index):
			continue
		var home := fresh.pieces[p.index].parts[0].global_transform
		if not home.is_equal_approx(p.at) and home.origin.distance_to(p.at.origin) > 0.03:
			wrong.push_back("%s %d is drawn %s from its body" % [l.pieces[p.index].type, p.index, home.origin - p.at.origin])
	sim.free_world()
	stage.queue_free()
	fresh.queue_free()
	say("draws " + l.id, wrong.is_empty(), "%d pieces" % l.pieces.size() if wrong.is_empty() else ", ".join(wrong))


# A path taken apart into its nodes and laid again is the same path.
func paths(l: Dictionary) -> void:
	var count := 0
	var worst := 0.0
	for p: Dictionary in l.pieces:
		if not Level.is_path(p):
			continue
		count += 1
		var q := p.duplicate(true)
		EditorLevel.lay_path(q, EditorLevel.path_nodes(q))
		for k in p.path.size():
			worst = maxf(worst, Level.tube_node_world(p, k + 1).distance_to(Level.tube_node_world(q, k + 1)))
	say("editor paths " + l.id, worst < 2e-3, "%d paths, nodes off by at most %.4f" % [count, worst])


# A new level is one that can be saved.
func blank() -> void:
	var l := EditorLevel.blank()
	var wrong := Level.problems(l)
	var back := Level.validate(JSON.parse_string(Levels.text_of(l)))
	say("editor blank", wrong.is_empty() and back.pieces.size() == 4, "4 pieces" if wrong.is_empty() else ", ".join(wrong))


# Four quarter turns of a group bring it back to where it was.
func turns() -> void:
	var l: Dictionary = Levels.list[0].duplicate(true)
	for k in 4:
		EditorLevel.turn(l.pieces, 90)
	var worst := 0.0
	for i in l.pieces.size():
		worst = maxf(worst, Level.origin_of(l.pieces[i]).distance_to(Level.origin_of(Levels.list[0].pieces[i])))
	say("editor turn", worst < 2e-3, "%d pieces back within %.4f" % [l.pieces.size(), worst])


# The inspector for one kind of piece: every field and button can be used, and every change undone.
func inspects(name: String, piece: Dictionary) -> void:
	var ground := Level.new_piece("slab")
	ground.w = 40.0
	ground.d = 40.0
	var p := piece.duplicate(true)
	if Level.is_platform(p):
		p.x = 60.0
	var ed := Editor.new({"id": "check", "name": "check", "pieces": [Level.new_piece("start", -4), Level.new_piece("goal", -4, 0, -6), ground, p]})
	run.root.add_child(ed)
	var stuck := PackedStringArray()
	var uses := 0
	for type: String in ["NumField", "BaseButton"]:
		var n := 0
		while true:
			ed.select(3)
			await _settle()
			var found := ed._panel._body.find_children("*", type, true, false)
			if n >= found.size():
				break
			var before := ed.level.duplicate(true)
			_use(found[n])
			await _settle()
			while ed.level != before and not ed._undo.is_empty():
				ed.undo()
			if ed.level != before:
				stuck.push_back("%s %d" % [type, n])
			uses += 1
			n += 1
	ed.queue_free()
	say("editor " + name, stuck.is_empty(), "%d fields and buttons" % uses if stuck.is_empty() else "can't undo " + ", ".join(stuck))


# The panel builds itself again on the next frame.
func _settle() -> void:
	await run.process_frame
	await run.process_frame


func _use(c: Control) -> void:
	if c is NumField:
		if c.editable:
			c.text = Levels.num(c.value + (c.step if c.value + c.step <= c.high else -c.step))
			c._enter()
	elif c is OptionButton:
		c.select((c.selected + 1) % c.item_count)
		c.item_selected.emit(c.selected)
	elif c is CheckBox:
		c.button_pressed = not c.button_pressed
	else:
		c.pressed.emit()
