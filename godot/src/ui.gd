class_name Ui
# The look every screen shares, frosted white glass with navy text, and small builders for what goes on them. Sizes
# are in UI pixels; the window scales them to the display.

const INK := Color("10233a")
const NAVY := Color("1f2a3a")
const NAVY_LIT := Color("2f3f56")
const GLASS := Color(1, 1, 1, 0.4)
const GLASS_EDGE := Color(1, 1, 1, 0.75)
const SHADOW := Color(INK, 0.12)
const RED := Color("b3261e")

const FONTS := {
	&"body": preload("res://fonts/chakra-petch-400.woff2"),
	&"semi": preload("res://fonts/chakra-petch-600.woff2"),
	&"bold": preload("res://fonts/chakra-petch-700.woff2"),
	&"display": preload("res://fonts/orbitron-700.woff2"),
	&"title": preload("res://fonts/orbitron-900.woff2"),
	&"mono": preload("res://fonts/jetbrains-mono-500.woff2"),
}

static var _spaced := {}
static var _glass: ShaderMaterial
static var _look: Theme


# A font, its letters set `spacing` pixels further apart.
static func font(kind := &"body", spacing := 0) -> Font:
	if spacing == 0:
		return FONTS[kind]
	var key := "%s %d" % [kind, spacing]
	if not _spaced.has(key):
		var f := FontVariation.new()
		f.base_font = FONTS[kind]
		f.spacing_glyph = spacing
		_spaced[key] = f
	return _spaced[key]


# Fits the UI to the display it is on.
static func set_up(window: Window) -> void:
	var fit := func() -> void:
		var scale := maxf(1, DisplayServer.screen_get_scale(window.current_screen)) if DisplayServer.get_name() != "headless" else 1.0
		window.content_scale_factor = scale
		glass().set_shader_parameter("px", scale)
	fit.call()
	window.dpi_changed.connect(fit)
	# The project's window size is in the screen's own pixels, which are tiny on a dense display.
	if window.content_scale_factor > 1 and window.mode == Window.MODE_WINDOWED and not window.is_embedded():
		window.size = Vector2(window.size) * window.content_scale_factor
		window.move_to_center()


# A screen's own layer over the 3D view: a cover for the whole window that lets clicks through, in the game's look.
static func over(screen: Node, order := 1) -> Control:
	var layer := CanvasLayer.new()
	layer.layer = order
	var out := cover(Control.new())
	out.theme = theme()
	layer.add_child(out)
	screen.add_child(layer)
	return out


static func theme() -> Theme:
	if _look == null:
		_look = _make_theme()
	return _look


static func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	for type: String in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, box(NAVY, 8, 14, 8))
		t.set_stylebox("hover", type, box(NAVY_LIT, 8, 14, 8))
		t.set_stylebox("pressed", type, box(NAVY_LIT, 8, 14, 8))
		t.set_stylebox("disabled", type, box(Color(NAVY, 0.4), 8, 14, 8))
		t.set_stylebox("focus", type, focus_ring(8))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		t.set_color(state, "Button", Color.WHITE)
		t.set_color(state, "OptionButton", Color.WHITE)
		t.set_color(state, "CheckBox", INK)
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	t.set_stylebox("focus", "ScrollContainer", StyleBoxEmpty.new())
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("separation", "VBoxContainer", 8)
	var tip := box(Color(NAVY, 0.95), 6, 8, 5)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", Color.WHITE)
	t.set_font_size("font_size", "TooltipLabel", 13)
	for type: String in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, field_box(Color("b7c3d1")))
		t.set_stylebox("read_only", type, field_box(Color("b7c3d1")))
		t.set_stylebox("focus", type, field_box(NAVY))
		for c: String in ["font_color", "font_selected_color", "caret_color", "font_readonly_color"]:
			t.set_color(c, type, INK)
		t.set_color("selection_color", type, Color("2ee8ff", 0.35))
	t.set_constant("minimum_character_width", "LineEdit", 0)
	var menu := box(Color(1, 1, 1, 0.97), 10, 6, 6)
	menu.shadow_color = Color(INK, 0.2)
	menu.shadow_size = 10
	t.set_stylebox("panel", "PopupMenu", menu)
	t.set_stylebox("hover", "PopupMenu", box(Color(INK, 0.08), 6))
	for c: String in ["font_color", "font_hover_color"]:
		t.set_color(c, "PopupMenu", INK)
	t.set_font_size("font_size", "PopupMenu", 14)
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_constant("item_start_padding", "PopupMenu", 8)
	t.set_constant("item_end_padding", "PopupMenu", 16)
	return t


# --- Boxes ---

static func box(col: Color, radius: float, pad_x := 0.0, pad_y := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(int(radius))
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func field_box(edge: Color) -> StyleBoxFlat:
	var s := box(Color.WHITE, 6, 6, 3)
	s.border_color = edge
	s.set_border_width_all(1)
	return s


# Glass takes the glass() material as well, on the control that draws the box.
static func glass_box(radius: float, pad_x := 0.0, pad_y := 0.0, fill := 0.4) -> StyleBoxFlat:
	var s := box(Color(1, 1, 1, fill), radius, pad_x, pad_y)
	s.border_color = GLASS_EDGE
	s.set_border_width_all(1)
	s.shadow_color = SHADOW
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 5)
	return s


static func focus_ring(radius: float) -> StyleBoxFlat:
	var s := box(Color.TRANSPARENT, radius + 2)
	s.draw_center = false
	s.border_color = Color(INK, 0.82)
	s.set_border_width_all(2)
	s.set_expand_margin_all(2)
	return s


# The blur behind every glass box.
static func glass() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = preload("res://shaders/glass.gdshader")
	return _glass


static func glass_panel(radius: float, pad_x: float, pad_y: float, child: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", glass_box(radius, pad_x, pad_y))
	p.material = glass()
	if child:
		p.add_child(child)
	return p


# --- Controls ---

static func label(text: String, size := 16, kind := &"body", col := INK, spacing := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind, spacing))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


# A card's heading.
static func heading(text: String) -> Label:
	var l := label(text.to_upper(), 22, &"display", INK, 1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(on_press)
	return b


static func ink(b: Button, col := INK) -> void:
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, col)
	b.add_theme_color_override("font_disabled_color", Color(col, 0.45))


static func boxes(b: Control, normal: StyleBox, hover: StyleBox, dead: StyleBox = null) -> void:
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("hover_pressed", hover)
	b.add_theme_stylebox_override("disabled", dead if dead else normal)


# A quiet button: see-through white, navy text.
static func ghost(text: String, on_press: Callable) -> Button:
	var b := button(text, on_press)
	ink(b)
	boxes(b, box(Color(1, 1, 1, 0.25), 8, 14, 8), box(Color(1, 1, 1, 0.45), 8, 14, 8))
	return b


static func display(b: Button, size: int, spacing: int) -> void:
	b.text = b.text.to_upper()
	b.add_theme_font_override("font", font(&"display", spacing))
	b.add_theme_font_size_override("font_size", size)


# The menus' big glass button; `primary` is its navy twin.
static func menu_button(text: String, on_press: Callable, primary := false, small := false) -> Button:
	var b := button(text, on_press)
	display(b, 13 if small else 17, 2 if small else 3)
	var pad := Vector2(14, 10) if small else Vector2(20, 14)
	if not small:
		b.custom_minimum_size.x = 240
	if primary:
		var made: Array[StyleBoxFlat] = []
		for alpha: float in [0.82, 0.95]:
			var s := glass_box(14, pad.x, pad.y)
			s.bg_color = Color(INK, alpha)
			s.border_color = Color("78dcff", 0.5)
			made.append(s)
		boxes(b, made[0], made[1])
	else:
		ink(b)
		boxes(b, glass_box(14, pad.x, pad.y, 0.32), glass_box(14, pad.x, pad.y, 0.5))
		b.material = glass()
	b.add_theme_stylebox_override("focus", focus_ring(14))
	lift(b, 1)
	return b


# One of a row of choices in a glass strip.
static func tab(text: String, on_press: Callable, active: bool, size := 14, pad := Vector2(26, 10), radius := 12.0) -> Button:
	var b := button(text, on_press)
	display(b, size, 2)
	if active:
		boxes(b, box(Color(INK, 0.82), radius, pad.x, pad.y), box(Color(INK, 0.82), radius, pad.x, pad.y))
	else:
		ink(b)
		boxes(b, box(Color.TRANSPARENT, radius, pad.x, pad.y), box(Color(1, 1, 1, 0.45), radius, pad.x, pad.y))
	return b


# Rises a hair under the mouse.
static func lift(c: Control, by: float) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_visual_only = true
	var to := func(y: float) -> void: c.create_tween().tween_property(c, "offset_transform_position:y", y, 0.12)
	c.mouse_entered.connect(to.bind(-by))
	c.mouse_exited.connect(to.bind(0.0))


# --- Layout ---

static func row(children: Array, gap := 8, centred := false) -> HBoxContainer:
	return _line(HBoxContainer.new(), children, gap, centred)


static func column(children: Array, gap := 8, centred := false) -> VBoxContainer:
	return _line(VBoxContainer.new(), children, gap, centred)


static func _line(b: BoxContainer, children: Array, gap: int, centred: bool) -> BoxContainer:
	b.add_theme_constant_override("separation", gap)
	if centred:
		b.alignment = BoxContainer.ALIGNMENT_CENTER
	for c: Control in children:
		if c:
			b.add_child(c)
	return b


static func margin(child: Control, left: float, top: float, right: float, bottom: float) -> MarginContainer:
	var m := MarginContainer.new()
	for side: Array in [["left", left], ["top", top], ["right", right], ["bottom", bottom]]:
		m.add_theme_constant_override("margin_" + side[0], int(side[1]))
	m.add_child(child)
	return m


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# Lets clicks through to what is behind, and covers all of its parent.
static func cover(c: Control, through := true) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE if through else Control.MOUSE_FILTER_STOP
	return c


static func centre(child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	cover(c)
	c.add_child(child)
	return c


static func clear(c: Node) -> void:
	for k in c.get_children():
		c.remove_child(k)
		k.queue_free()


static func time_text(s: float) -> String:
	return "%d:%05.2f" % [floori(s / 60), fmod(s, 60)]


# A small picture from SVG shapes drawn on a 16 x 16 grid.
static func icon(shapes: String, size: float) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="%s" height="%s">%s</svg>' % [size, size, shapes], 4)
	img.generate_mipmaps()
	var out := ImageTexture.create_from_image(img)
	out.set_size_override(Vector2i(int(size), int(size)))
	return out


# --- Over everything ---

# Puts `card` in the middle of `over`, which waits shaded behind it. Free what this returns to close it.
static func shade(over: Control, card: Control) -> Control:
	var out := cover(Control.new(), false)
	var dark := ColorRect.new()
	dark.color = Color(INK, 0.25)
	out.add_child(cover(dark))
	# Lets the card's glass see the shade.
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	out.add_child(copy)
	out.add_child(centre(card))
	over.add_child(out)
	return out


# Asks before doing `then`; without a `yes` it only tells.
static func ask(over: Control, text: String, yes: String, then: Callable) -> void:
	var words := label(text)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 340
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var closing: Array[Control] = []
	var no := ghost("Cancel" if yes != "" else "OK", func() -> void: closing[0].queue_free())
	var buttons := row([no], 10, true)
	if yes != "":
		buttons.add_child(button(yes, func() -> void:
			closing[0].queue_free()
			then.call()))
		buttons.move_child(no, 1)
	closing.append(shade(over, glass_panel(14, 32, 24, column([words, buttons], 16))))
	no.grab_focus(true)


static func tell(over: Control, text: String) -> void:
	ask(over, text, "", Callable())
