class_name Svg
extends RefCounted
# A picture drawn as SVG text and rasterised by the engine, which works headless too. Coordinates are logical
# pixels, y down; the picture comes out `scale` times that size.

var size: Vector2
var scale: float
var _body := PackedStringArray()


func _init(w: float, h: float, back: Color, by := 1.0) -> void:
	size = Vector2(w, h)
	scale = by
	rect(0, 0, w, h, back)


static func css(c: Color) -> String:
	return "#" + c.to_html(false)


static func points(pts: PackedVector2Array) -> String:
	var out := PackedStringArray()
	for v in pts:
		out.push_back("%.3f,%.3f" % [v.x, v.y])
	return " ".join(out)


func raw(text: String) -> void:
	_body.push_back(text)


func rect(x: float, y: float, w: float, h: float, col: Color, r := 0.0) -> void:
	raw('<rect x="%.3f" y="%.3f" width="%.3f" height="%.3f" rx="%.3f" fill="%s"/>' % [x, y, w, h, r, css(col)])


func circle(x: float, y: float, r: float, col: Color) -> void:
	raw('<circle cx="%.3f" cy="%.3f" r="%.3f" fill="%s"/>' % [x, y, r, css(col)])


func ring(x: float, y: float, r: float, width: float, col: Color) -> void:
	raw('<circle cx="%.3f" cy="%.3f" r="%.3f" fill="none" stroke="%s" stroke-width="%.3f"/>' % [x, y, r, css(col), width])


func polygon(pts: PackedVector2Array, col: Color) -> void:
	raw('<polygon points="%s" fill="%s"/>' % [points(pts), css(col)])


# A stroked line; `closed` joins it back to its start, `dash` is an SVG dash list.
func line(pts: PackedVector2Array, col: Color, width: float, closed := false, round_caps := false, dash := "", dash_offset := 0.0) -> void:
	raw('<%s points="%s" fill="none" stroke="%s" stroke-width="%.3f" stroke-linejoin="miter" stroke-miterlimit="10" stroke-linecap="%s"%s/>' % [
		"polygon" if closed else "polyline", points(pts), css(col), width, "round" if round_caps else "butt",
		"" if dash == "" else ' stroke-dasharray="%s" stroke-dashoffset="%.3f"' % [dash, dash_offset]])


func image() -> Image:
	var text := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % [size.x, size.y, "".join(_body)]
	var out := Image.new()
	out.load_svg_from_string(text, scale)
	return out


func texture() -> ImageTexture:
	var img := image()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
