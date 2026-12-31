@tool
class_name LevelCatalog
extends Resource
# Every level the game offers: levels/catalog.tres. A new level scene is added to one of its worlds in the inspector.

@export var worlds: Array[LevelWorld] = []


func shown() -> Array[LevelWorld]:
	return worlds.filter(func(w: LevelWorld) -> bool: return not w.hidden)


func world_of(entry: LevelEntry) -> LevelWorld:
	for w in worlds:
		if entry in w.levels:
			return w
	return null


func entry_for(scene: String) -> LevelEntry:
	for w in worlds:
		for l in w.levels:
			if ResourceUID.ensure_path(l.scene) == scene:
				return l
	return null


# The level played after this one, or null.
func after(entry: LevelEntry) -> LevelEntry:
	var w := world_of(entry)
	if w == null:
		return null
	for l in w.levels.slice(w.levels.find(entry) + 1):
		if not l.hidden:
			return l
	return null
