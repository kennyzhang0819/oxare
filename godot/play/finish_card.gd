class_name FinishCard
extends Control
# What a finished level is answered with: the time, the falls, and where to go from here.

signal again
signal left


func _ready() -> void:
	%Again.pressed.connect(again.emit)
	%Levels.pressed.connect(left.emit)


# `next` is the level after this one, or null.
func open(time: float, best: bool, falls: int, next: LevelEntry) -> void:
	%Time.text = Settings.time_text(time)
	%Best.visible = best
	%Falls.visible = falls >= 0
	%Falls.text = "No falls" if falls == 0 else "1 fall" if falls == 1 else "%d falls" % falls
	%Next.visible = next != null
	if next:
		%Next.pressed.connect(func() -> void: Game.play(next.scene))
	modulate.a = 0
	show()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35).set_delay(0.5)
	(%Next if next else %Again).grab_focus(true)
