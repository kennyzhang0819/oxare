extends PanelContainer
# The performance readout, off unless the player turns it on.

const _EVERY := 0.5

var _since := 0.0
var _frames := 0

@onready var _text: Label = $Text


func _ready() -> void:
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = Settings.show_stats
	set_process(visible)
	var view := get_viewport()
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), visible)


func _process(delta: float) -> void:
	_since += delta
	_frames += 1
	if _since < _EVERY:
		return
	var view := get_viewport()
	var rid := view.get_viewport_rid()
	var px := Vector2(get_window().size) * view.scaling_3d_scale
	_text.text = "\n".join([
		"%d fps  %.1f ms" % [roundi(_frames / _since), _since / _frames * 1000],
		"gpu %.1f ms  cpu %.1f ms" % [RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()],
		"script %.1f ms  physics %.2f ms" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000],
		"draws %d  tris %dk" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000],
		"%d×%d %s" % [px.x, px.y, Quality.NAMES[Settings.quality].to_lower()],
		"video %d MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576),
	])
	_since = 0
	_frames = 0
