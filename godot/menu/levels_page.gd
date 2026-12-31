class_name LevelsPage
extends Control
# The level select: a tab for each world, and in it a card for each of its levels.

signal left

const _CARD := preload("res://menu/level_card.tscn")

# The tab open, kept from one visit to the next.
static var _open := 0

@onready var _tabs: HBoxContainer = %Tabs
@onready var _cards: HFlowContainer = %Cards


func _ready() -> void:
	%Back.pressed.connect(left.emit)
	var group := ButtonGroup.new()
	var worlds := Game.CATALOG.shown()
	for i in worlds.size():
		var tab := Button.new()
		tab.text = worlds[i].title.to_upper()
		tab.theme_type_variation = &"Tab"
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = i == _open
		tab.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		tab.pressed.connect(_show_world.bind(i))
		_tabs.add_child(tab)
	_show_world(_open)


func take_focus() -> void:
	var first: Control = _cards.get_child(0) if _cards.get_child_count() else %Back
	first.grab_focus(true)


func _show_world(i: int) -> void:
	_open = i
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	var world := Game.CATALOG.shown()[i]
	var levels := world.shown()
	for n in levels.size():
		var card: LevelCard = _CARD.instantiate()
		card.level = levels[n]
		card.code = "%s%d" % [world.tag, n + 1]
		_cards.add_child(card)
	%Empty.visible = levels.is_empty()
