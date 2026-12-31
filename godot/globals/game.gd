extends CanvasLayer
# Goes from screen to screen behind a short fade.

const CATALOG: LevelCatalog = preload("res://levels/catalog.tres")
const _FADE := 0.18

var _busy := false
var _veil := ColorRect.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = 100
	_veil.color = Color(0.039, 0.043, 0.059, 0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.hide()
	add_child(_veil)


func show_menu(page := &"Home") -> void:
	_go(func() -> Node:
		var menu: Menu = load("res://menu/menu.tscn").instantiate()
		menu.first_page = page
		return menu)


# Plays a level scene, whether or not the catalog lists it.
func play(scene: String) -> void:
	_go(func() -> Node:
		var level: Level = load(scene).instantiate()
		var play: Play = load("res://play/walk.tscn" if level is Room else "res://play/play.tscn").instantiate()
		play.level = level
		play.entry = CATALOG.entry_for(ResourceUID.ensure_path(scene))
		return play)


func _go(make: Callable) -> void:
	if _busy:
		return
	_busy = true
	_veil.show()
	await create_tween().tween_property(_veil, "color:a", 1.0, _FADE).finished
	get_tree().paused = false
	get_tree().change_scene_to_node(make.call())
	await get_tree().scene_changed
	# Two frames for the new screen to settle, so its first hitch stays hidden.
	await get_tree().process_frame
	await get_tree().process_frame
	await create_tween().tween_property(_veil, "color:a", 0.0, _FADE).finished
	_veil.hide()
	_busy = false
