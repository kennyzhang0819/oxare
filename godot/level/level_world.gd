@tool
class_name LevelWorld
extends Resource
# A tab of the level select: a set of levels, in the order they are played.

@export var title := ""
## Goes before a level's number: C3 is Classic's third.
@export var tag := ""
@export var levels: Array[LevelEntry] = []


func shown() -> Array[LevelEntry]:
	return levels.filter(func(l: LevelEntry) -> bool: return not l.hidden)
