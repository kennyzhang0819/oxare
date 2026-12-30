class_name QualityChoice
extends OptionButton
# Picks how much the graphics card is asked to do.


func _ready() -> void:
	for name in Quality.NAMES:
		add_item(name)
	select(Settings.quality)
	item_selected.connect(func(i: int) -> void: Settings.put(&"quality", i))
