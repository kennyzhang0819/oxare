class_name Menu
extends Node3D
# The home screen, options and level select, over open sky and sea with the camera slowly turning. `admin` swaps the
# player's level list for the admin panel; Ctrl+Shift+S flips between them. It only hides the tools, it is no lock.

signal play(index: int)
signal edit(level: Dictionary)
signal toggle_admin

const PAGE := {"grid": 24, "list": 50}
const CARD := 220.0

# The world tab open, the way levels are shown and the first level on the page, kept while the menu is rebuilt.
static var _world := "classic"
static var _first := 0

var _admin: bool
var _scenery := Scenery.new()
var _camera := Camera3D.new()
var _overlay: Control
var _page: Control
var _back := Callable()
# The level select's parts, redrawn as its tab, page or view changes; null when it is not open.
var _tabs: HBoxContainer
var _tools: HBoxContainer
var _items: Control
var _scroll: ScrollContainer


# `at_levels` opens on the level select instead of home.
func _init(admin: bool, at_levels := false) -> void:
	_admin = admin
	add_child(_scenery)
	_camera.fov = 50
	_camera.near = 0.1
	_camera.far = 1000
	_camera.position = Vector3(0, 10, 0)
	add_child(_camera)
	_overlay = Ui.over(self)
	var g := Gradient.new()
	g.colors = [Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.3)]
	var wash := GradientTexture2D.new()
	wash.gradient = g
	wash.fill_to = Vector2(0, 1)
	var veil := TextureRect.new()
	veil.texture = wash
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_overlay.add_child(Ui.cover(veil))
	if admin or at_levels:
		_show_levels.call_deferred()
	else:
		_show_home.call_deferred()


func _ready() -> void:
	_camera.make_current()


func _process(_delta: float) -> void:
	var a := Time.get_ticks_msec() / 1000.0 * 0.03
	_camera.look_at(Vector3(sin(a) * 40, 2, cos(a) * 40))
	_scenery.follow(_camera.position)


func _open(page: Control, back := Callable()) -> void:
	if _page:
		_page.queue_free()
	_tabs = null
	_page = Ui.cover(page)
	_back = back
	_overlay.add_child(_page)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	var act := Callable()
	if event.physical_keycode == KEY_S and event.ctrl_pressed and event.shift_pressed:
		act = toggle_admin.emit
	elif event.keycode == KEY_ESCAPE:
		act = _back
	elif event.keycode in [KEY_LEFT, KEY_RIGHT] and _tabs:
		act = _turn.bind(-1 if event.keycode == KEY_LEFT else 1)
	if act.is_valid():
		# First, as acting may take this screen away.
		get_viewport().set_input_as_handled()
		act.call()


# --- Home and options ---

func _show_home() -> void:
	var start := Ui.menu_button("Start", _show_levels, true)
	_open(Ui.centre(Ui.column([Title.new(), Ui.row([Ui.column([start, Ui.menu_button("Options", _show_options), Ui.menu_button("Quit", get_tree().quit)], 12)], 0, true)], 24)))
	start.grab_focus(true)


func _show_options() -> void:
	var card := Ui.glass_panel(14, 32, 24, Ui.column([Ui.heading("Options"), Options.panel()], 8))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var back := Ui.menu_button("Back", _show_home, false, true)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var all := Ui.column([Title.new(), card, back], 18, true)
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := _scroller()
	scroll.add_child(all)
	_open(scroll, _show_home)


static func _scroller() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return s


# --- Level select ---

# Back, world tabs and tools in a bar along the top, the view switch and pager under them, and one page of levels
# scrolling below. Only the page shown is built, pictures included.
func _show_levels() -> void:
	var tools_left := Ui.row([Ui.menu_button("Back", toggle_admin.emit if _admin else _show_home, false, true)])
	var tools_right := Ui.row([])
	if _admin:
		tools_right = Ui.row([
			Ui.menu_button("+ New level", _new_level, true, true),
			Ui.menu_button("Rebuild thumbs", _rebuild_thumbs, false, true),
		])
	tools_right.alignment = BoxContainer.ALIGNMENT_END
	for side: Control in [tools_left, tools_right]:
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tabs := Ui.row([], 4)
	var strip := Ui.glass_panel(16, 4, 4, tabs)
	(strip.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(1, 1, 1, 0.32)
	var tools := Ui.row([], 14)
	_scroll = _scroller()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_items = Control.new()
	_open(Ui.column([Ui.margin(Ui.column([Ui.row([tools_left, strip, tools_right], 12), MaxWidth.new(4 * CARD + 48, tools)], 12), 16, 16, 16, 8), _scroll], 0), toggle_admin.emit if _admin else _show_home)
	_tabs = tabs
	_tools = tools
	_fill_levels()


# The levels a world shows, as indices into Levels.list. Hidden ones are the admin's playgrounds; players see and
# number only the public ones.
func _shown() -> Array[int]:
	var out: Array[int] = []
	for i in Levels.list.size():
		var l := Levels.list[i]
		if Level.world_of(l) == _world and (_admin or not l.get("hidden", false)):
			out.append(i)
	return out


static func _view() -> String:
	return Settings.read("game", "level_view", "grid")


func _turn(by: int) -> void:
	_go(_first / PAGE[_view()] + by)


func _go(page: int) -> void:
	var size: int = PAGE[_view()]
	_first = clampi(page, 0, maxi(0, ceili(_shown().size() / float(size)) - 1)) * size
	_fill_levels()


func _fill_levels() -> void:
	Ui.clear(_tabs)
	for w: Dictionary in Level.WORLDS:
		_tabs.add_child(Ui.tab(w.name, func() -> void:
			_world = w.id
			_first = 0
			_fill_levels(), w.id == _world))
	var shown := _shown()
	var view := _view()
	var size: int = PAGE[view]
	var last := maxi(0, ceili(shown.size() / float(size)) - 1)
	var page := mini(_first / size, last)
	var from := page * size
	var to := mini(shown.size(), from + size)

	Ui.clear(_tools)
	var views := Ui.row([], 2)
	for v: String in PAGE:
		var b := Ui.tab(v, func() -> void:
			Settings.write("game", "level_view", v)
			_fill_levels(), v == view, 12, Vector2(12, 6), 9)
		b.icon = _view_icon(v)
		b.add_theme_constant_override("h_separation", 7)
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(state, Color.WHITE if v == view else Ui.INK)
		views.add_child(b)
	var strip := Ui.glass_panel(12, 3, 3, views)
	_tools.add_child(strip)
	var note := "%d–%d of %d" % [from + 1, to, shown.size()] if not shown.is_empty() else "No levels yet"
	if not Levels.errors.is_empty():
		note += "   %s" % Levels.errors[0]
	_tools.add_child(Ui.label(note, 13, &"mono", Color(Ui.INK, 0.7)))
	if last > 0:
		_tools.add_child(Ui.spacer())
		_tools.add_child(_pager(page, last))

	if _items.get_parent():
		_items.get_parent().queue_free()
	_items = _grid() if view == "grid" else Ui.column([], 6)
	for k in range(from, to):
		_items.add_child(_item(shown[k], k + 1, view))
	var holder := MaxWidth.new(4 * CARD + 48, Ui.margin(_items, 0, 16, 0, 32))
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(holder)
	_scroll.scroll_vertical = 0


static func _grid() -> HFlowContainer:
	var g := HFlowContainer.new()
	g.alignment = FlowContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	return g


static func _view_icon(view: String) -> Texture2D:
	var body := '<rect x="1" y="1" width="6" height="6" rx="1.5"/><rect x="9" y="1" width="6" height="6" rx="1.5"/><rect x="1" y="9" width="6" height="6" rx="1.5"/><rect x="9" y="9" width="6" height="6" rx="1.5"/>'
	if view == "list":
		body = '<rect x="1" y="2" width="14" height="3" rx="1.2"/><rect x="1" y="6.5" width="14" height="3" rx="1.2"/><rect x="1" y="11" width="14" height="3" rx="1.2"/>'
	return Ui.icon('<g fill="#fff">%s</g>' % body, 14)


func _pager(page: int, last: int) -> Control:
	var out := Ui.row([], 4)
	var add := func(text: String, tip: String, to: int, off: bool) -> void:
		var b := Ui.ghost(text, _go.bind(to))
		b.tooltip_text = tip
		b.disabled = off
		b.focus_mode = Control.FOCUS_NONE
		out.add_child(b)
	add.call("«", "First page", 0, page == 0)
	add.call("‹", "Previous page (←)", page - 1, page == 0)
	out.add_child(Ui.label("Page %d of %d" % [page + 1, last + 1], 13, &"semi"))
	add.call("›", "Next page (→)", page + 1, page == last)
	add.call("»", "Last page", last, page == last)
	return out


# A level's card in the grid or row in the list, `n` its number there. The player presses it whole; the admin gets its
# picture to press, Edit and a menu.
func _item(i: int, n: int, view: String) -> Control:
	var level := Levels.list[i]
	var grid := view == "grid"
	var hidden: bool = level.get("hidden", false)
	var fill := 0.4 if grid else 0.5
	var pad := Rect2(8, 8, 8, 10) if grid else Rect2(6, 6, 12, 6)
	var boxes: Array[StyleBoxFlat] = []
	for a: float in [fill, 0.6 if grid else 0.68]:
		var s := Ui.glass_box(14 if grid else 12, 0, 0, a)
		s.content_margin_left = pad.position.x
		s.content_margin_top = pad.position.y
		s.content_margin_right = pad.size.x
		s.content_margin_bottom = pad.size.y
		if not grid:
			s.shadow_size = 0
		boxes.append(s)
	var tile := Tile.new(boxes[0], boxes[1], not _admin)
	tile.pressed.connect(play.emit.bind(i))

	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size = Vector2(CARD - 16, (CARD - 16) / 1.6) if grid else Vector2(96, 60)
	picture.mouse_filter = Control.MOUSE_FILTER_PASS if not _admin else Control.MOUSE_FILTER_STOP
	if hidden:
		picture.modulate.a = 0.45
	if _admin:
		picture.tooltip_text = "Play"
		picture.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		picture.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
				play.emit(i))
	Thumbs.show(picture.set_texture, level, 14 if grid else 26)

	var name_label := Ui.label("%s. %s" % [Level.level_code(level, n), level.name], 14 if grid else 15, &"semi")
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var best: Variant = Settings.read("best", level.id, null)
	var sub: String = "%s.json%s" % [level.id, " · hidden" if hidden else ""] if _admin else Ui.time_text(best) if best != null else "--:--.--"
	var text := Ui.column([name_label, Ui.label(sub, 12, &"mono", Color(Ui.INK, 0.65))], 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var parts: Array = [picture, text]
	if _admin:
		var edit_button := Ui.button("Edit", func() -> void: edit.emit(level.duplicate(true)))
		Ui.display(edit_button, 12, 2)
		edit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var actions := Ui.row([edit_button, _more(level)], 6)
		if not grid:
			actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts.append(actions)
	var body: BoxContainer = Ui.column(parts, 8) if grid else Ui.row(parts, 16)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	for c: Control in [text, text.get_child(0), text.get_child(1)]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(body)
	Ui.lift(tile, 2 if grid else 0)
	return tile


# --- The admin's tools ---

func _more(level: Dictionary) -> Button:
	var b := MenuButton.new()
	b.text = "⋯"
	b.flat = false
	b.tooltip_text = "More"
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Ui.ink(b, Color.WHITE)
	Ui.boxes(b, Ui.box(Ui.NAVY, 8, 12, 7), Ui.box(Ui.NAVY_LIT, 8, 12, 7))
	var acts: Array[Callable] = []
	var menu := b.get_popup()
	var add := func(text: String, act: Callable) -> void:
		menu.add_item(text)
		acts.append(act)
	add.call("Duplicate", _duplicate.bind(level))
	add.call("Make public" if level.get("hidden", false) else "Make hidden", _rewrite.bind(level, func(l: Dictionary) -> void:
		if not l.erase("hidden"):
			l.hidden = true))
	for w: Dictionary in Level.WORLDS:
		if w.id != Level.world_of(level):
			add.call("Move to %s" % w.name, _rewrite.bind(level, func(l: Dictionary) -> void:
				l.erase("world")
				if w.id != "classic":
					l.world = w.id))
	add.call("Delete", _delete.bind(level))
	menu.set_item_icon_modulate(menu.item_count - 1, Ui.RED)
	menu.index_pressed.connect(func(k: int) -> void: acts[k].call())
	return b


func _new_level() -> void:
	var level := EditorLevel.blank()
	if _world != "classic":
		level.world = _world
	edit.emit(level)


# Reports `wrong`, or shows the levels as they now are.
func _after(wrong: String) -> void:
	if wrong != "":
		Ui.tell(_overlay, wrong)
		return
	Levels.refresh()
	Thumbs.refresh()
	_fill_levels()


# Rewrites the level's file with `change` made.
func _rewrite(level: Dictionary, change: Callable) -> void:
	var next := level.duplicate(true)
	change.call(next)
	_after(Levels.save(next))


# Saves a copy under the next free id.
func _duplicate(level: Dictionary) -> void:
	var next := level.duplicate(true)
	next.id = EditorLevel.free_id(level.id)
	next.name = "%s copy" % level.name
	_after(Levels.save(next))


func _delete(level: Dictionary) -> void:
	Ui.ask(_overlay, "Delete “%s” (%s.json)? This removes the file." % [level.name, level.id], "Delete", func() -> void:
		var wrong := Levels.remove(level.id)
		if wrong == "":
			Thumbs.remove(level.id)
		_after(wrong))


# Takes and saves every level's picture again, after a change to how pieces look.
func _rebuild_thumbs() -> void:
	if not Levels.can_save():
		Ui.tell(_overlay, "Saving thumbnails only works when running from the project folder")
		return
	var note := Ui.label("", 16)
	var card := Ui.shade(_overlay, Ui.glass_panel(14, 32, 24, note))
	var wrong := ""
	for k in Levels.list.size():
		note.text = "Thumbnails %d / %d" % [k + 1, Levels.list.size()]
		wrong = await Thumbs.save(Levels.list[k])
		if wrong != "":
			break
	card.queue_free()
	_after(wrong)
