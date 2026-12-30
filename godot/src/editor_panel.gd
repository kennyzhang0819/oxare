class_name EditorPanel
extends Control
# The editor's side panel (the level, tools, snaps and the pieces to add) and beside it the inspector for what is
# selected. Every change goes through Editor.change, so it can be undone.

const WIDTH := 300.0
# The sections of pieces to add; a type in none of them lands in Misc, but for the retired ones, which still load from
# old level files.
const PALETTE := [
	["Platforms", ["slab", "curve", "ramp", "hole"]],
	["Interactables", ["bridge", "kicker", "jump", "plank", "seesaw", "board", "stool", "bean", "crate", "barrel", "cube", "bumper", "magnet", "blockade", "barrier", "gate", "pillar", "hoop"]],
	["Connectors", ["tube", "rails", "fence"]],
	["Misc", ["start", "goal", "support", "column"]],
]
const RETIRED := ["spinner", "block"]
const LEAN := [["rot", 15.0], ["tilt", 15.0], ["roll", 15.0]]
# Each type's number fields and how far a step moves them.
const FIELDS := {
	"slab": [["w", 0.5], ["d", 0.5], ["rot", 15.0], ["tilt", 15.0], ["roll", 15.0], ["twist", 15.0], ["curl", 15.0]],
	"curve": [["inner", 0.5], ["outer", 0.5], ["radius", 0.5], ["rot", 15.0], ["roll", 15.0]],
	"ramp": [["w", 0.5], ["d", 0.5], ["rot", 15.0], ["rise", 1.0]],
	"bridge": [["w", 0.5], ["d", 0.5], ["rot", 15.0]],
	"rails": [["rot", 15.0]],
	"plank": [["w", 0.5], ["h", 0.5], ["rot", 15.0], ["tilt", 5.0]],
	"seesaw": [["w", 0.5], ["d", 0.5], ["h", 0.1], ["rot", 15.0], ["tilt", 1.0]],
	"board": [["w", 0.5], ["d", 0.5], ["rot", 15.0], ["tilt", 5.0], ["roll", 5.0]],
	"support": [["w", 0.5], ["h", 1.0], ["reach", 0.5], ["rot", 15.0], ["roll", 180.0]],
	"gate": [["w", 0.5], ["d", 0.5], ["h", 0.5], ["rot", 15.0]],
	"kicker": [["w", 0.5], ["d", 0.5], ["h", 0.1], ["flat", 0.5]] + LEAN,
	"block": [["w", 0.5], ["h", 0.5], ["d", 0.5], ["rot", 15.0]],
	"blockade": LEAN, "barrier": LEAN, "cube": LEAN, "pillar": LEAN, "bumper": LEAN, "magnet": LEAN, "hoop": LEAN,
	"crate": [["w", 0.1], ["h", 0.1], ["d", 0.1]] + LEAN,
	"barrel": [["r", 0.1], ["h", 0.1]] + LEAN,
	"stool": [["w", 0.5], ["h", 0.1], ["d", 0.5], ["rot", 15.0], ["track", 1.0], ["offset", 0.5]],
	"bean": [["rot", 15.0], ["turn", 15.0], ["len", 0.1], ["speed", 0.5], ["wait", 0.5], ["offset", 0.5]],
	"jump": [["w", 0.5], ["d", 0.5]] + LEAN + [["rise", 0.5]],
	"hole": [["w", 0.5], ["d", 0.5]] + LEAN,
	"column": [["h", 0.5]] + LEAN,
	"spinner": [["length", 0.5], ["speed", 0.1]],
	"tube": [["rot", 15.0]],
	"fence": [["rot", 15.0]],
}
# What the panel calls each field; the level files keep the short keys.
const LABELS := {
	"w": "width", "d": "depth", "h": "height", "rot": "rotate (°)", "tilt": "tilt (°)", "roll": "roll (°)", "twist": "twist (°)", "curl": "curl (°)",
	"rise": "rise (layers)", "flat": "flat deck", "inner": "inner radius", "outer": "outer radius", "r": "radius", "len": "length",
	"track": "track length", "offset": "start offset", "reach": "reach (stem out)", "wait": "wait (s)", "bend": "bend radius", "top": "top width", "turn": "turn (°)",
}

var _ed: Editor
var _name: LineEdit
var _id: LineEdit
var _problems := Ui.label("", 13, &"body", Ui.RED)
var _notice := Ui.label("", 13)
var _notice_left := 0.0
var _here: Button
var _hitboxes: Button
var _inspector := PanelContainer.new()
var _scroll: ScrollContainer
var _body := VBoxContainer.new()
# The selection the inspector was last built for, whether it needs building again, and whether it is just now.
var _shows := []
var _stale := true
var _building := false


func _init(editor: Editor) -> void:
	_ed = editor
	Ui.cover(self)
	theme = Ui.theme().duplicate()
	theme.default_font_size = 13
	for type: String in ["Button", "OptionButton"]:
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			theme.set_stylebox(state, type, Ui.box(Ui.NAVY_LIT if state in ["hover", "pressed"] else Ui.NAVY, 8, 10, 6))
	theme.set_icon("arrow", "OptionButton", Ui.icon('<path d="M4 6l4 4 4-4" fill="none" stroke="#10233a" stroke-width="2"/>', 14))
	theme.set_icon("unchecked", "CheckBox", Ui.icon('<rect x="1" y="1" width="14" height="14" rx="3" fill="#fff" stroke="#8a9aac" stroke-width="1.4"/>', 15))
	theme.set_icon("checked", "CheckBox", Ui.icon('<rect x="1" y="1" width="14" height="14" rx="3" fill="#1f2a3a"/><path d="M4 8.4l2.8 2.8L12 5.4" fill="none" stroke="#fff" stroke-width="2"/>', 15))

	var back := Ui.button("←", _ed.left.emit)
	back.tooltip_text = "Leave the editor"
	back.focus_mode = FOCUS_NONE
	Ui.ink(back)
	Ui.boxes(back, Ui.box(Color(1, 1, 1, 0.85), 20), Ui.box(Color.WHITE, 20))
	back.add_theme_font_size_override("font_size", 20)
	back.position = Vector2(12, 12)
	back.size = Vector2(40, 40)
	add_child(back)

	var white := Ui.box(Color(1, 1, 1, 0.94), 0)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", white)
	side.set_anchors_preset(PRESET_RIGHT_WIDE)
	side.offset_left = -WIDTH
	add_child(side)
	var tools := _scroller()
	side.add_child(tools)
	tools.add_child(_tools())

	var corner := Ui.box(Color(1, 1, 1, 0.94), 0, 10, 10)
	corner.corner_radius_top_left = 12
	corner.corner_radius_bottom_left = 12
	_inspector.add_theme_stylebox_override("panel", corner)
	_inspector.set_anchors_preset(PRESET_TOP_RIGHT)
	_inspector.offset_left = -2 * WIDTH - 1
	_inspector.offset_right = -WIDTH - 1
	_scroll = _scroller()
	_inspector.add_child(_scroll)
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	_scroll.add_child(_body)
	add_child(_inspector)


static func _scroller() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return s


# --- The side panel ---

func _tools() -> Control:
	_name = LineEdit.new()
	_name.text_changed.connect(func(t: String) -> void: _ed.level.name = t)
	_id = LineEdit.new()
	var odd := RegEx.create_from_string("[^a-z0-9-]")
	_id.text_changed.connect(func(t: String) -> void: _ed.level.id = odd.sub(t, "-", true))
	for f: LineEdit in [_name, _id]:
		f.custom_minimum_size.x = 172
	_here = _quiet("Play At", "Play from a spot you click (P)", func() -> void: _ed.arm_drop(not _ed.dropping))
	_hitboxes = _quiet("Hitboxes", "Show every collider exactly as the physics has it (H)", _ed.toggle_hitboxes)
	var buttons := HFlowContainer.new()
	for b: Button in [_strong("Play", "", _ed.play_level), _here, _quiet("Undo", "Ctrl+Z", _ed.undo), _quiet("Redo", "Ctrl+Shift+Z", _ed.redo), _strong("Save", "Ctrl+S", _ed.save), _hitboxes]:
		buttons.add_child(b)
	var snaps := Ui.column([
		_row("Platform snap", _pick(_snaps(), EditorLevel.platform_snap, "Drag, arrow-key and paste increment for platforms", func(v: float) -> void:
			EditorLevel.platform_snap = v
			Settings.write("editor", "platform_snap", v)
			_ed.refresh())),
		_row("Structure snap", _pick(_snaps(), EditorLevel.structure_snap, "Drag, arrow-key and paste increment for structures", func(v: float) -> void:
			EditorLevel.structure_snap = v
			Settings.write("editor", "structure_snap", v)
			_ed.refresh())),
		_row("Grid y", _num(EditorLevel.grid_y, Level.HEIGHT_STEP, func(v: float) -> void: _ed.set_grid_y(v)), "Height of the white grid; new pieces are placed on it"),
	], 6)
	for l: Label in [_problems, _notice]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = WIDTH - 20
		l.visible = false
	var out := Ui.column([
		_part(Ui.column([_title("Level"), _row("name", _name), _row("id", _id)], 4)), _rule(),
		_part(buttons), _rule(), _part(snaps), _rule(), _part(_palette()), _part(_problems), _part(_notice),
	], 0)
	out.size_flags_horizontal = SIZE_EXPAND_FILL
	return out


static func _snaps() -> Array:
	return EditorLevel.SNAPS.map(func(v: float) -> Array: return [v, Levels.num(v)])


static func _part(c: Control) -> Control:
	return Ui.margin(c, 10, 8, 10, 8)


static func _rule() -> Control:
	var r := ColorRect.new()
	r.color = Color("dde4ec")
	r.custom_minimum_size.y = 1
	return r


static func _title(text: String) -> Label:
	return Ui.label(text.to_upper(), 11, &"display", Color(Ui.INK, 0.7), 1)


# A button per kind of piece, each showing what the piece looks like.
func _palette() -> Control:
	var out := Ui.column([], 8)
	var listed := []
	for s: Array in PALETTE:
		listed.append_array(s[1])
	var buttons := {}
	for s: Array in PALETTE:
		var types: Array = s[1].duplicate()
		if s[0] == "Misc":
			types.append_array(Level.PIECE_TYPES.filter(func(t: String) -> bool: return not t in listed and not t in RETIRED))
		out.add_child(Ui.label(s[0].to_upper(), 11, &"semi", Color("6a7a8c"), 1))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		out.add_child(flow)
		for t: String in types:
			var kinds := [[t, func() -> Dictionary: return Level.new_piece(t)]]
			for v: Dictionary in Level.PIECE_VARIANTS:
				if v.base == t:
					kinds.append([v.name, Thumbs.variant.bind(v)])
			for k: Array in kinds:
				var b := Ui.button("", func() -> void: _ed.add_piece(k[1].call()))
				b.tooltip_text = k[0]
				b.focus_mode = FOCUS_NONE
				b.custom_minimum_size = Vector2(62, 48)
				b.expand_icon = true
				b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				var plain := Ui.box(Color("eef3f8"), 8, 3, 3)
				plain.border_color = Color("c9d6e3")
				plain.set_border_width_all(1)
				var over: StyleBoxFlat = plain.duplicate()
				over.bg_color = Color("dfeaf5")
				over.border_color = Color("2d7d46")
				Ui.boxes(b, plain, over)
				flow.add_child(b)
				buttons[k[0]] = b
	Thumbs.pieces(_picture.bind(buttons))
	return out


func _picture(kind: String, picture: Texture2D, buttons: Dictionary) -> void:
	if buttons.has(kind):
		buttons[kind].icon = picture


# --- Small builders ---

func _strong(text: String, tip: String, act: Callable) -> Button:
	var b := Ui.button(text, act)
	b.tooltip_text = tip
	b.focus_mode = FOCUS_NONE
	return b


func _quiet(text: String, tip: String, act: Callable) -> Button:
	var b := _strong(text, tip, act)
	_lit(b, false)
	return b


static func _lit(b: Button, on: bool) -> void:
	if on:
		Ui.ink(b, Color.WHITE)
		Ui.boxes(b, Ui.box(Ui.NAVY, 8, 10, 6), Ui.box(Ui.NAVY_LIT, 8, 10, 6))
	else:
		Ui.ink(b)
		Ui.boxes(b, Ui.box(Color(Ui.INK, 0.05), 8, 10, 6), Ui.box(Color(Ui.INK, 0.12), 8, 10, 6))


func _num(value: float, step: float, act: Callable, width := 72.0) -> NumField:
	var f := NumField.new(value, step, width)
	f.changed.connect(func(v: float) -> void:
		if not _building:
			act.call(v))
	return f


# Choices as [value, text]; `act` is handed the value picked.
func _pick(options: Array, value: Variant, tip: String, act: Callable) -> OptionButton:
	var b := OptionButton.new()
	b.tooltip_text = tip
	b.focus_mode = FOCUS_NONE
	b.fit_to_longest_item = false
	b.custom_minimum_size.x = 72
	Ui.ink(b)
	var plain := Ui.field_box(Color("b7c3d1"))
	plain.content_margin_right = 22
	Ui.boxes(b, plain, plain)
	for k in options.size():
		b.add_item(options[k][1])
		if options[k][0] == value:
			b.select(k)
	b.item_selected.connect(func(k: int) -> void: act.call(options[k][0]))
	return b


func _row(text: String, c: Control, tip := "") -> Control:
	var words := Ui.label(text, 13)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	var out := Ui.row([words, c], 8)
	out.tooltip_text = tip
	return out


func _check(text: String, tip: String, on: bool, act: Callable) -> Control:
	var b := CheckBox.new()
	b.text = text
	b.tooltip_text = tip
	b.button_pressed = on
	b.focus_mode = FOCUS_NONE
	b.toggled.connect(act)
	return b


# A field of `rec` that is a number, as a labelled row; `small` packs it into a line of them.
func _field(rec: Dictionary, key: String, step: float, small := false) -> Control:
	var f := _num(rec.get(key, 0.0), step, func(v: float) -> void: _ed.change(func() -> void: rec[key] = v), 46.0 if small else 72.0)
	return Ui.row([Ui.label(LABELS.get(key, key), 13), f], 3) if small else _row(LABELS.get(key, key), f)


# Drops `key` when `v` is what goes without saying.
static func _keep(rec: Dictionary, key: String, v: Variant, unsaid: Variant) -> void:
	if v == unsaid:
		rec.erase(key)
	else:
		rec[key] = v


static func _flow(children: Array) -> HFlowContainer:
	var out := HFlowContainer.new()
	out.add_theme_constant_override("h_separation", 6)
	out.add_theme_constant_override("v_separation", 4)
	for c: Control in children:
		out.add_child(c)
	return out


# --- Keeping up ---

func say(text: String, wrong := false) -> void:
	_notice.text = text
	_notice.add_theme_color_override("font_color", Ui.RED if wrong else Color("1f6b3a"))
	_notice.visible = true
	_notice_left = 2.5


# Builds the inspector again, once no button is held: a field commits as focus leaves it, and building at once would
# take away the button just being pressed.
func refresh(problems: Array[String]) -> void:
	_problems.text = " · ".join(problems)
	_problems.visible = not problems.is_empty()
	_stale = true


func show_tools(dropping: bool, hitboxes: bool) -> void:
	_lit(_here, dropping)
	_lit(_hitboxes, hitboxes)


func _process(delta: float) -> void:
	if _notice.visible:
		_notice_left -= delta
		_notice.visible = _notice_left > 0
	if _stale and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_stale = false
		_rebuild()
	# As tall as it needs, up to a quarter of the window.
	_scroll.custom_minimum_size.y = minf(_body.get_combined_minimum_size().y, get_viewport_rect().size.y / 4 - 20)
	_inspector.size.y = 0


func _fields() -> Array[Node]:
	return _body.find_children("*", "NumField", true, false)


func _rebuild() -> void:
	_building = true
	if not _name.has_focus():
		_name.text = _ed.level.name
	if not _id.has_focus():
		_id.text = _ed.level.id
	var now := _ed.selection()
	var same := now == _shows
	var at := _fields().find(get_viewport().gui_get_focus_owner()) if same else -1
	var top := _scroll.scroll_vertical if same else 0
	_shows = now
	Ui.clear(_body)
	_inspector.visible = not now.is_empty()
	if now.size() > 1:
		_build_group(now.size())
	elif now.size() == 1:
		_build_piece(now[0], _ed.level.pieces[now[0]])
	_building = false
	var fields := _fields()
	if at >= 0 and at < fields.size():
		fields[at].grab_focus()
	_scroll.set_deferred("scroll_vertical", top)


# --- The inspector ---

func _build_group(count: int) -> void:
	var lift := func(by: float) -> void: _ed.change(func() -> void:
		for p in _ed.selected():
			p.y = EditorLevel.r3(p.y + by))
	_body.add_child(_title("%d pieces selected" % count))
	_body.add_child(_row("raise by", _num(0, Level.HEIGHT_STEP, lift), "Raise every selected piece by this much together (negative lowers); E / Q step a layer"))
	_body.add_child(_flow([
		_quiet("▼ layer", "Lower them all a layer (Q)", lift.bind(-Level.LAYER_H)),
		_quiet("▲ layer", "Raise them all a layer (E)", lift.bind(Level.LAYER_H)),
		_quiet("⟳ 90°", "Turn them 90° together, as one group about their middle (R)", func() -> void: _ed.change(func() -> void: EditorLevel.turn(_ed.selected(), 90))),
	]))
	_body.add_child(_ends())


func _ends() -> Control:
	return _flow([_quiet("Duplicate", "Ctrl+D", _ed.duplicate_selected), _quiet("Delete", "Delete", _ed.remove_selected)])


func _build_piece(index: int, p: Dictionary) -> void:
	var type: String = p.type
	var add := func(c: Control) -> void: _body.add_child(c)
	add.call(_title("%s #%d" % [type, index]))
	var across := EditorLevel.grid_of(p)
	add.call(_field(p, "x", across))
	add.call(_field(p, "y", Level.HEIGHT_STEP))
	add.call(_field(p, "z", across))
	for f: Array in FIELDS.get(type, []):
		if f[0] == "radius":
			add.call(_radius(p))
		elif f[0] in EditorLevel.SNAPPED.get(type, []):
			var g := EditorLevel.platform_snap
			add.call(_row(LABELS.get(f[0], f[0]), _num(p.get(f[0], 0.0), g, func(v: float) -> void: _ed.change(func() -> void: p[f[0]] = EditorLevel.to(g, v)))))
		else:
			add.call(_field(p, f[0], f[1]))
	var set_to := func(act: Callable) -> void: _ed.change(act)
	var side: bool = p.get("side", false)
	if type == "plank" and not side:
		add.call(_field(p, "base", 0.1))
	if Level.is_platform(p) and not Level.is_tilted(p):
		add.call(_fence_sides(p))
	if type == "plank":
		add.call(_check("side", "Hang it on the side wall of the nearest platform edge, so it falls out across the gap", side, func(on: bool) -> void: set_to.call(func() -> void:
			_keep(p, "side", on, false)
			if on:
				EditorLevel.attach_to_edge(_ed.level, p))))
	if type in Level.MIRRORED:
		add.call(_check("mirror", "Flip it left for right (M)", p.get("mirror", false), func(on: bool) -> void: set_to.call(func() -> void:
			_keep(p, "mirror", on, false)
			EditorLevel.settle(_ed.level, p))))
	if type == "kicker":
		add.call(_check("slides sideways", "Let the ball push it left and right along an invisible track", Level.is_sliding(p), func(on: bool) -> void: set_to.call(func() -> void:
			if on:
				p.track = maxf(Level.KICKER_TRACK, p.w)
				p.offset = 0.0
				p.erase("roll")
			else:
				p.erase("track")
				p.erase("offset"))))
		if Level.is_sliding(p):
			add.call(_field(p, "track", 1))
			add.call(_field(p, "offset", 0.5))
		if p.has("top"):
			add.call(_field(p, "top", 0.1))
	if type == "curve":
		add.call(_row("turn", _pick([[90.0, "corner: 90°"], [180.0, "C: 180°"], [270.0, "3/4: 270°"]], Level.curve_sweep(p), "A corner turns 90 degrees; a C turns 180, two corners in one piece with no seam; a 3/4 turns 270, its far end heading back across the near end's line (inner at least 4)",
			func(v: float) -> void: set_to.call(_keep.bind(p, "sweep", v, 90.0)))))
		add.call(_row("roll about", _pick([["a", "end a"], ["b", "end b"]], p.get("rollAt", "a"), "The end a rolled curve turns about: that end stays put and banks; the other end swings round",
			func(v: String) -> void: set_to.call(_keep.bind(p, "rollAt", v, "a")))))
	if type == "slab":
		add.call(_check("treadmill", "Rods instead of a tiled top, carrying the ball toward the far end (local -z); turn it with rotate", Level.is_belt(p), func(on: bool) -> void: set_to.call(_keep.bind(p, "belt", on, false))))
		if not Level.is_belt(p):
			add.call(_check("glass", "A see-through pane instead of the tiled top and underside; the rim, holes and physics stay a slab's", Level.is_glass(p), func(on: bool) -> void: set_to.call(_keep.bind(p, "glass", on, false))))
	if type == "stool":
		var deep := Level.stool_along_z(p)
		add.call(_row("slides", _quiet("front ↕ back" if deep else "left ↔ right", "Switch between sliding left and right (its width) and front and back (its depth)", func() -> void: set_to.call(func() -> void:
			_keep(p, "slide", "x" if deep else "z", "x")
			p.track = maxf(p.track, p.w if deep else p.d)))))
	if type in ["plank", "seesaw", "board"]:
		add.call(_check("freeze until touched", "Hold the start pose until something touches it; unticked, physics runs from the start", p.get("freeze", false), func(on: bool) -> void: set_to.call(_keep.bind(p, "freeze", on, false))))
	if type == "seesaw":
		add.call(_row("dips", _pick([["", "either end"], ["+z", "+z end only"], ["-z", "-z end only"]], p.get("dips", ""), "Which end weight can push down. One end only: the board stops at level, so weight on the other end never tips it (the marker shows the end that dips)",
			func(v: String) -> void: set_to.call(_keep.bind(p, "dips", v, "")))))
	if type == "rails":
		var ends := [["top", "top: stands over it, turns down into it"], ["side", "side: goes into its wall"], ["end", "end: stops in the air, closed round"]]
		var settle := func(key: String, v: Variant) -> void: set_to.call(func() -> void:
			p[key] = v
			EditorLevel.settle(_ed.level, p))
		add.call(_row("lines", _pick([[2.0, "2 rails"], [1.0, "1 rail"]], float(p.lines), "", func(v: float) -> void: settle.call("lines", v))))
		add.call(_row("end a", _pick(ends, p.a, "", func(v: String) -> void: settle.call("a", v))))
		add.call(_row("end b", _pick(ends, p.b, "", func(v: String) -> void: settle.call("b", v))))
	if type == "bean":
		add.call(_row("route", _pick([["pingpong", "ping-pong: out and back"], ["loop", "loop: last node back to start"]], p.loop, "Ping-pong rolls the path out and back, waiting at each end; loop closes it with a straight run back to the first node and goes round",
			func(v: String) -> void: set_to.call(func() -> void: p.loop = v))))
		add.call(_row("facing", _pick([["", "fixed: one way all run"], ["follow", "follow: tip leads the path"]], p.get("face", ""), "Fixed keeps the bean lying one way for the whole run; follow turns it to lie along its way, tip first, round every bend and back on the return",
			func(v: String) -> void: set_to.call(_keep.bind(p, "face", v, "")))))
	if Level.is_path(p):
		_build_path(p)
	var plain := type == "slab" and not Level.is_belt(p) and not Level.is_curled(p)
	if plain and not Level.is_twisted(p) and not Level.is_tilted(p) and not Level.is_moving(p):
		_build_shape(p)
	if plain and not Level.is_shaped(p):
		_build_movement(p)
	add.call(_ends())


# The centre line's radius: moves inner and outer together, keeping the lane as wide as it is.
func _radius(p: Dictionary) -> Control:
	var g := EditorLevel.platform_snap
	var w: float = p.outer - p.inner
	return _row("radius", _num((p.inner + p.outer) / 2, g, func(v: float) -> void: _ed.change(func() -> void:
		p.inner = maxf(0, EditorLevel.to(g, v - w / 2))
		p.outer = p.inner + w)), "The centre line's radius: moves inner and outer together, keeping the lane as wide as it is")


# One button per side of the platform: adds a fence along that whole side, its own piece from then on.
func _fence_sides(p: Dictionary) -> Control:
	var out := _flow([Ui.label("fence a side", 13)])
	for s in Level.fence_sides(p):
		out.add_child(_quiet(s.key, "Add a fence piece along this side of the platform", func() -> void:
			var made := Level.platform_fence(p, s.key)
			_ed.change(func() -> void: _ed.level.pieces.append_array(made))
			if not made.is_empty():
				_ed.select(_ed.level.pieces.size() - 1)))
	return out


# A slab's shape: for each side, how far its two ends are pushed out (or in, negative) and how far its middle bows out
# (or in). All zero is a plain rectangle, and the shape is dropped.
func _build_shape(p: Dictionary) -> void:
	_body.add_child(_title("Shape"))
	for q: Array in [["n", "w", "e"], ["e", "n", "s"], ["s", "w", "e"], ["w", "n", "s"]]:
		var line := _flow([Ui.label(q[0].to_upper(), 11, &"mono", Color(Ui.INK, 0.7))])
		for key: String in [q[1], q[2], "bow"]:
			var side: Dictionary = p.get("shape", {}).get(q[0], {})
			var f := _num(side.get(key, 0.0), 0.5, func(v: float) -> void: _ed.change(func() -> void:
				var shape: Dictionary = p.get("shape", {})
				var s: Dictionary = shape.get(q[0], {})
				_keep(s, key, EditorLevel.to(0.5, v), 0.0)
				_keep(shape, q[0], s, {})
				_keep(p, "shape", shape, {})), 48)
			f.tooltip_text = "How far the %s side's middle bows out" % q[0] if key == "bow" else "How far the %s side is pushed out at its %s end" % [q[0], key]
			line.add_child(Ui.row([Ui.label(key, 11, &"mono"), f], 3))
		_body.add_child(line)


# A slab's movement: a toggle that makes it a moving platform or a fixed one again, and while it moves its schedule.
func _build_movement(p: Dictionary) -> void:
	_body.add_child(_title("Movement"))
	var tip := "A moving platform carries everything standing on it"
	if not Level.is_moving(p):
		_body.add_child(_flow([_strong("Make it move", tip, func() -> void: _ed.change(func() -> void: p.move = Level.new_move()))]))
		return
	var m: Dictionary = p.move
	_body.add_child(_flow([_quiet("Stop moving", tip, func() -> void: _ed.change(func() -> void: p.erase("move")))]))
	_body.add_child(_flow([_field(m, "speed", 0.5, true), _field(m, "wait", 0.5, true), _field(m, "offset", 0.5, true)]))
	_body.add_child(_row("route", _pick([["pingpong", "ping-pong: out and back"], ["loop", "loop: last stop back to start"]], m.loop, "", func(v: String) -> void: _ed.change(func() -> void: m.loop = v))))
	for k in m.stops.size():
		var s: Dictionary = m.stops[k]
		var g := EditorLevel.platform_snap
		_body.add_child(_flow([Ui.label(str(k + 1), 13, &"semi"), _field(s, "x", g, true), _field(s, "y", Level.HEIGHT_STEP, true), _field(s, "z", g, true), _field(s, "wait", 0.5, true),
			_quiet("remove", "Remove this stop", func() -> void: _ed.change(func() -> void: m.stops.remove_at(k)))]))
	_body.add_child(_flow([_quiet("Add stop", "Add a stop 8 further along the way the last leg went", func() -> void: _ed.change(func() -> void:
		var at := Vector3.ZERO
		var way := Vector3.ZERO
		for s: Dictionary in m.stops:
			way = Vector3(s.x, s.y, s.z) - at
			at += way
		at += (way.normalized() if way.length() > 1e-6 else Vector3(0, 0, -1)) * 8
		m.stops.append({"x": EditorLevel.r3(at.x), "y": EditorLevel.r3(at.y), "z": EditorLevel.r3(at.z), "wait": 0.0})))]))
	_hint("Stops are offsets from the platform's start (before rotate). It eases in and out of every stop at up to its speed; the start offset starts it that many seconds into its schedule. Everything standing on it where the level places it rides with it.")


func _hint(text: String) -> void:
	var l := Ui.label(text, 12, &"body", Color(Ui.INK, 0.7))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - 24
	_body.add_child(l)


# A path's nodes: a row per node (relative to the first, before rotate), the turn at each one between with its sharp or
# smooth switch, the curve of each segment, and what can be done to them.
func _build_path(p: Dictionary) -> void:
	var smooth: bool = p.get("smooth", false)
	var turns := Level.tube_turns(p)
	var g := EditorLevel.platform_snap
	var last: int = p.path.size()
	_body.add_child(_title("Path"))
	_body.add_child(_row("shape", _quiet("smooth curve" if smooth else "corners & arcs", "Smooth curve: one curve through every node, never a corner (drag the small dots to add nodes). Corners & arcs: straight runs, rounded or sharp corners and arc segments", func() -> void:
		_ed.pick_node(-1, -1)
		_ed.change(func() -> void:
			_keep(p, "smooth", not smooth, false)
			if not smooth:
				for n: Dictionary in p.path:
					n.erase("mid")))))
	for k in last + 1:
		if k > 0 and not smooth:
			_body.add_child(_curve_row(p, k))
		var row := _flow([_tag("end" if k == 0 or k == last else str(k), k == _ed.node, func() -> void: _ed.pick_node(k, -1))])
		if k == 0:
			# World x y z, like the piece's own fields, but moving this end alone.
			for axis: Array in [["x", 0, g], ["y", 1, Level.HEIGHT_STEP], ["z", 2, g]]:
				var f := _num(p[axis[0]], axis[2], func(v: float) -> void: _ed.edit_path(func(ns: Array[Dictionary]) -> void: ns[0].at[axis[1]] = v), 46)
				f.tooltip_text = "Moves this end alone; the piece's %s above moves the whole %s" % [axis[0], p.type]
				row.add_child(Ui.row([Ui.label(axis[0], 13), f], 3))
		else:
			var n: Dictionary = p.path[k - 1]
			for axis: Array in [["x", g], ["y", Level.HEIGHT_STEP], ["z", g]]:
				row.add_child(Ui.row([Ui.label(axis[0], 13), _num(n[axis[0]], axis[1], func(v: float) -> void: _ed.change(func() -> void:
					n[axis[0]] = v
					EditorLevel.fit_mids(p)), 46)], 3))
			if k < last and not smooth:
				var round_it: bool = n.bend > 0
				row.add_child(Ui.label("%d°" % roundi(turns[k]), 12, &"body", Color(Ui.INK, 0.7)))
				var bend := _quiet("smooth" if round_it else "sharp", "Sharp elbow or smooth bend (B)", func() -> void: _ed.change(func() -> void: n.bend = 0.0 if round_it else Level.TUBE_BEND))
				_lit(bend, round_it)
				row.add_child(bend)
				if round_it:
					row.add_child(_field(n, "bend", 0.5, true))
		if p.type == "rails" and (k == 0 or k == last):
			var end := "a" if k == 0 else "b"
			var f := _num(EditorLevel.r3(Level.rails_end_yaw(p, end, _ed.level)), 15, func(v: float) -> void: _ed.change(func() -> void: p[end + "Yaw"] = v), 50)
			f.tooltip_text = "Heading of the rails out of this end, in degrees (R / Shift+R turn it 15)"
			row.add_child(Ui.row([Ui.label("turn", 13), f], 3))
			if p.has(end + "Yaw"):
				row.add_child(_quiet("auto", "Back to the worked-out heading", func() -> void: _ed.change(func() -> void: p.erase(end + "Yaw"))))
		_body.add_child(row)
	_body.add_child(_flow([
		_quiet("Split", "Insert a node halfway along the segment after the picked node", _ed.split_node),
		_quiet("Remove node", "Remove the picked node (Delete)", _ed.remove_node),
		_quiet("Extend", "Carry on 4 past the last node", _ed.extend_path),
		_quiet("Reverse", "Number the nodes from the other end", _ed.reverse_path),
	]))
	_hint("Click a node here or its ball in the view, then drag it or use the arrows, E / Q for height, B sharp or smooth, Delete to remove it. The small dot halfway along each segment %s." % ("pulls a new node out of the curve" if smooth else "bends it into a curve"))


func _tag(text: String, picked: bool, act: Callable) -> Button:
	var b := _strong(text, "Pick it", act)
	b.add_theme_font_override("font", Ui.font(&"semi"))
	Ui.ink(b)
	Ui.boxes(b, Ui.box(Color("ffe89a") if picked else Color.TRANSPARENT, 6, 5, 3), Ui.box(Color("fff3c4"), 6, 5, 3))
	b.custom_minimum_size.x = 34
	return b


# The curve of the segment arriving at node k: its point's x y z, each held between the segment's two nodes on that
# axis, and the curve kept inside that box.
func _curve_row(p: Dictionary, k: int) -> Control:
	var n: Dictionary = p.path[k - 1]
	var box := Level.mid_bounds(p, k - 1)
	var c := box.get_center()
	var at: Dictionary = n.get("mid", {"x": EditorLevel.r3(c.x), "y": EditorLevel.r3(c.y), "z": EditorLevel.r3(c.z)})
	var out := _flow([_tag("curve", k == _ed.mid, func() -> void: _ed.pick_node(-1, k))])
	for axis: Array in [["x", 0], ["y", 1], ["z", 2]]:
		var i: int = axis[1]
		var f := _num(at[axis[0]], 0.5, func(v: float) -> void: _ed.change(func() -> void:
			var want := Vector3(at.x, at.y, at.z)
			want[i] = v
			var got := Level.fit_mid(p, k - 1, want)
			if not got.is_equal_approx(want):
				say("Curve kept inside its segment")
			n.mid = {"x": EditorLevel.r3(got.x), "y": EditorLevel.r3(got.y), "z": EditorLevel.r3(got.z)}), 46)
		f.low = box.position[i]
		f.high = box.end[i]
		f.editable = box.size[i] > 1e-6
		f.tooltip_text = "%s must be between %s and %s (the two nodes' %s)" % [axis[0], Levels.num(EditorLevel.r3(f.low)), Levels.num(EditorLevel.r3(f.high)), axis[0]]
		out.add_child(Ui.row([Ui.label(axis[0], 12), f], 3))
	if n.has("mid"):
		out.add_child(_quiet("straighten", "Make this segment straight again", func() -> void: _ed.change(func() -> void: n.erase("mid"))))
	return out
