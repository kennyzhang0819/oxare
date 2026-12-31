class_name LevelCard
extends Button
# A level in the level select: its picture, dark until it has been finished, name and best time. Pressed, it is played.

# Both set before this enters the tree.
var level: LevelEntry
var code := ""


func _ready() -> void:
	var best := Settings.best_time(level.id())
	%Picture.texture = level.picture(is_finite(best))
	%Name.text = "%s  %s" % [code, level.title]
	%Best.text = Settings.time_text(best)
	accessibility_name = level.title
	pressed.connect(func() -> void: Game.play(level.scene))
	for s: Signal in [mouse_entered, focus_entered]:
		s.connect(_lift.bind(-3.0))
	for s: Signal in [mouse_exited, focus_exited]:
		s.connect(_lift.bind(0.0))


func _lift(to: float) -> void:
	create_tween().tween_property(self, "offset_transform_position:y", to, 0.1)
