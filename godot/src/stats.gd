class_name Stats
extends PanelContainer
# The performance readout, top right while playing: off unless the player turns it on.

const GROUP := &"stats"
const REFRESH := 0.5

var _text := Ui.label("", 12, &"mono")
var _since := 0.0
var _frames := 0
var _script := 0.0
var _sim := 0.0


func _init() -> void:
	add_to_group(GROUP)
	add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.55), 12, 12, 8))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	grow_horizontal = GROW_DIRECTION_BEGIN
	offset_right = -12
	offset_top = 54
	add_child(_text)
	refresh()


static func enabled() -> bool:
	return Settings.read("game", "stats", false)


static func set_enabled(on: bool) -> void:
	Settings.write("game", "stats", on)
	(Engine.get_main_loop() as SceneTree).call_group(GROUP, "refresh")


func refresh() -> void:
	visible = enabled()


# Once a frame; `sim_ms` is how long the game's own part of its physics steps took.
func count(delta: float, sim_ms: float) -> void:
	if not visible:
		return
	_since += delta
	_frames += 1
	_sim += sim_ms
	_script += Performance.get_monitor(Performance.TIME_PROCESS) * 1000
	if _since < REFRESH:
		return
	var px := get_window().size
	_text.text = "\n".join([
		"%d fps  %.1f ms" % [roundi(_frames / _since), _since / _frames * 1000],
		"script %.1f ms  sim %.2f ms  physics %.2f ms" % [_script / _frames, _sim / _frames, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000],
		"draws %s  tris %s" % [_short(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), _short(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))],
		"%d×%d @%sx" % [px.x, px.y, get_window().content_scale_factor],
		"video %d MB  heap %d MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576],
	])
	_since = 0
	_frames = 0
	_sim = 0
	_script = 0


static func _short(n: float) -> String:
	return "%.2fM" % (n / 1e6) if n >= 1e6 else "%dk" % roundi(n / 1e3) if n >= 1e4 else str(int(n))
