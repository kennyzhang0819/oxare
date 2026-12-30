class_name Title
extends Control
# The game's name in the menu buttons' frosted glass.

# Its letters in Orbitron Black at size 100, their feet at y 86.
const LETTERS := [
	"M20.2 86Q16.2 86 12.8 84Q9.4 82 7.4 78.6Q5.4 75.2 5.4 71.2V28.8Q5.4 24.7 7.4 21.3Q9.4 18 12.8 16Q16.2 14 20.2 14H62.6Q66.6 14 70 16Q73.3 18 75.3 21.3Q77.4 24.7 77.4 28.8V71.2Q77.4 75.2 75.3 78.6Q73.3 82 70 84Q66.6 86 62.6 86ZM20.9 70.4H61.7V29.6H20.9Z",
	"M97.4 86V80.7L123.1 50L97.4 19.3V14H113.5L133.5 37.7L153.3 14H169.4V19.3L143.6 50L169.4 80.6V86H153.3L133.3 62.4L113.5 86Z",
	"M189.8 86V28.8Q189.8 24.7 191.8 21.3Q193.8 18 197.2 16Q200.6 14 204.6 14H246.9Q251 14 254.3 16Q257.7 18 259.8 21.3Q261.8 24.7 261.8 28.8V86H246.1V62.8H205.3V86ZM205.3 47.2H246.1V29.6H205.3Z",
	"M339.1 86L318.2 61.1H338.5L355.1 80.7V86ZM283.2 86V14.1H340.3Q344.4 14.1 347.8 16.1Q351.1 18.1 353.2 21.5Q355.2 24.9 355.2 28.9V47.5Q355.2 51.5 353.2 54.9Q351.1 58.3 347.8 60.3Q344.4 62.3 340.3 62.3L298.7 62.4V86ZM298.7 46.7H339.5V29.6H298.7Z",
	"M375.9 86V14H442.4V29.6H391.6V42.2H432.5V57.8H391.6V70.4H442.4V86Z",
]
# The part of that drawing the control covers, and the room round it for the shadow.
const VIEW := Rect2(-6, 6, 456, 86)
const PAD := 24.0
# Drawn once, big enough for the largest title on a dense display.
const DETAIL := 5.0

static var _pictures: Array[Texture2D] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_horizontal = SIZE_SHRINK_CENTER
	if _pictures.is_empty():
		var border := ' stroke="#fff" stroke-width="5" stroke-linejoin="round"'
		_pictures = [_paint(""), _paint(border, [0.0, -3.5])]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/title.gdshader")
	m.set_shader_parameter("ring", _pictures[1])
	material = m
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _paint(border: String, lifts := [0.0]) -> Texture2D:
	var s := VIEW.grow(PAD)
	var body := ""
	for y: float in lifts:
		body += '<path transform="translate(%s %s)" d="%s" fill="#fff"%s/>' % [-s.position.x, y - s.position.y, "".join(LETTERS), border]
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % [s.size.x, s.size.y, body], DETAIL)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_fit)


func _fit() -> void:
	var v := get_viewport_rect().size
	custom_minimum_size = VIEW.size * clampf(minf(v.x * 0.19, v.y * 0.3), 64, 260) / 100
	queue_redraw()


func _draw() -> void:
	var k := custom_minimum_size.x / VIEW.size.x
	draw_texture_rect(_pictures[0], Rect2(Vector2.ZERO, custom_minimum_size).grow(PAD * k), false)
