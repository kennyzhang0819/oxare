extends RefCounted
# How each room can be solved, as steps for a bot on foot: where to go in x and z, with a `jump` to get there or not, when
# (an expression on the room). A lantern in the way is pushed along: the hero is 0.8 behind its middle.
# `behind` goes to where one can be pushed the way of `to` from.

const WALKS := {
	"dusk/01_arrival": [
		{"to": Vector2(-1.8, 2.6)}, {"to": Vector2(3.6, 0.2)}, {"to": Vector2(4, -2.6), "jump": true}, {"to": Vector2(4, -5.6), "jump": true}, {"to": Vector2(2.9, -5.6)}, {"to": Vector2(-1.7, -5.6), "jump": true},
		{"to": Vector2(-1.7, -9)}, {"to": Vector2(0, -10.5)}, {"to": Vector2(0, -12.8)}],
	"dusk/02_weight": [
		{"to": Vector2(3.6, 5.2)}, {"behind": "Lantern", "to": Vector2(-1, 0), "near": 0.12}, {"to": Vector2(-5.8, 3.6), "near": 0.12}, {"to": Vector2(-3.6, 1.6)}, {"to": Vector2(-2.6, 1.2), "when": "get_node(\"CourtGate\").is_open()"}, {"to": Vector2(-2.6, -4.2)}, {"to": Vector2(-2.6, 1.4)}, {"to": Vector2(-4.5, 5.4)}, {"to": Vector2(-8.2, 5.4)}, {"behind": "Lantern", "to": Vector2(1, 0), "near": 0.12}, {"to": Vector2(8.2, 3.6), "near": 0.12}, {"to": Vector2(7.6, 5.2)}, {"behind": "Lantern", "to": Vector2(0, -1), "near": 0.12}, {"to": Vector2(9, 0.45), "near": 0.12}, {"to": Vector2(9, 1.6)}, {"to": Vector2(9, -0.5), "jump": true}, {"to": Vector2(9, -2.4), "jump": true}, {"to": Vector2(6.8, -4.4)}, {"to": Vector2(4.4, -9)}, {"to": Vector2(4.4, -12.6)}],
	"dusk/03_over_the_edge": [
		{"to": Vector2(0, 6)}, {"to": Vector2(0, 3.6), "jump": true}, {"to": Vector2(0, 1), "jump": true, "near": 0.12}, {"to": Vector2(-3.4, 1), "near": 0.12}, {"to": Vector2(0, 1), "near": 0.12}, {"to": Vector2(3.4, 1), "near": 0.12}, {"to": Vector2(4.2, 3.4)}, {"behind": "LanternEast", "to": Vector2(1, 0), "near": 0.12}, {"to": Vector2(6.7, 1), "near": 0.12}, {"to": Vector2(5, 3)}, {"to": Vector2(5, 6)}, {"to": Vector2(-5, 6)}, {"to": Vector2(-4.2, 3.4)}, {"behind": "LanternWest", "to": Vector2(-1, 0), "near": 0.12}, {"to": Vector2(-6.7, 1), "near": 0.12}, {"to": Vector2(-5, -1.4)}, {"to": Vector2(0, -4.4)}, {"to": Vector2(0, -10.2), "when": "get_node(\"CourtGate\").is_open()"}, {"to": Vector2(0, -5)}, {"to": Vector2(5.4, -5.4)}, {"to": Vector2(5.4, -15.2)}, {"to": Vector2(0, -16.2)}, {"to": Vector2(0, -18)}],
	"dusk/04_set_free": [
		{"to": Vector2(-4, 7.4)}, {"behind": "LanternOut", "to": Vector2(-1, 0), "near": 0.12}, {"to": Vector2(-8.7, 6), "near": 0.12}, {"to": Vector2(-7, 3)}, {"to": Vector2(-5, 1.4)}, {"to": Vector2(-3.4, -1.6), "when": "get_node(\"LeftGate\").is_open()"}, {"to": Vector2(-3.4, -4.4)}, {"to": Vector2(-5, -5)}, {"behind": "LanternIn", "to": Vector2(0, 1), "near": 0.12}, {"to": Vector2(-5, 1.8), "near": 0.12}, {"to": Vector2(-6.4, 1.4)}, {"behind": "LanternIn", "to": Vector2(1, 0), "near": 0.12}, {"to": Vector2(0.7, 2.6), "near": 0.12}, {"to": Vector2(-1, 4.2)}, {"to": Vector2(-7.5, 4.4)}, {"to": Vector2(-11.2, 4.4)}, {"behind": "LanternOut", "to": Vector2(1, 0), "near": 0.12}, {"to": Vector2(0.7, 6), "near": 0.12}, {"to": Vector2(-0.6, 4.3)}, {"to": Vector2(3.2, 4.3)}, {"to": Vector2(5, 1.6)}, {"to": Vector2(5, -4), "when": "get_node(\"RightGate\").is_open()"}, {"to": Vector2(5, 1.2)}, {"to": Vector2(0, 1)}, {"to": Vector2(0, -10)}, {"to": Vector2(0, -13)}],
	"dusk/05_through": [
		{"to": Vector2(-1, 6)}, {"behind": "LanternLow", "to": Vector2(1, 0), "near": 0.12}, {"to": Vector2(3.65, 6), "near": 0.12}, {"to": Vector2(2.9, 6)}, {"to": Vector2(4.4, 6), "jump": true}, {"to": Vector2(5.9, 6), "jump": true}, {"to": Vector2(5.9, 7.2)}, {"to": Vector2(7.6, 7.3)}, {"behind": "LanternHigh", "to": Vector2(0, -1), "near": 0.12}, {"to": Vector2(7.6, 4.05), "near": 0.12}, {"to": Vector2(9.7, 3.4)}, {"to": Vector2(9.7, 8.8)}, {"to": Vector2(4.35, 8.8)}, {"behind": "LanternLow", "to": Vector2(0, -1), "near": 0.12}, {"to": Vector2(4.35, 3.4), "near": 0.12}, {"to": Vector2(3, 3.4)}, {"to": Vector2(3, 1.2)}, {"to": Vector2(5.4, 1.2)}, {"behind": "LanternLow", "to": Vector2(-1, 0), "near": 0.12}, {"to": Vector2(-7.2, 2.6), "near": 0.12}, {"to": Vector2(-6, 4.4)}, {"to": Vector2(-3, 1)}, {"to": Vector2(9.2, 0.7)}, {"behind": "LanternHigh", "to": Vector2(-1, 0), "near": 0.12}, {"to": Vector2(-3.6, 2.2), "near": 0.12}, {"to": Vector2(-3, 4)}, {"behind": "LanternHigh", "to": Vector2(0, -1), "near": 0.12}, {"to": Vector2(-4.4, -5.85), "near": 0.12}, {"to": Vector2(-4.4, 1.2)}, {"to": Vector2(4.4, 1.2)}, {"to": Vector2(4.4, -6.25), "when": "get_node(\"SecondGate\").is_open()"}, {"to": Vector2(4.4, 1.2)}, {"to": Vector2(0, 1)}, {"to": Vector2(0, -12.2)}, {"to": Vector2(0, -15.2)}],
}


# Walks the hero through the steps, one physics step at a time. What went wrong comes back, nothing if all went well.
static func walk(tree: SceneTree, room: Room, hero: Hero, steps: Array, each := Callable()) -> String:
	var done := [false]
	room.finished.connect(func() -> void: done[0] = true)
	for i in steps.size():
		var stop: Dictionary = steps[i]
		var when := Expression.new()
		if stop.has("when"):
			when.parse(stop.when)
		var leapt := false
		var ok := false
		for n in 120 * 15:
			var goal: Vector2 = stop.to
			if stop.has("behind"):
				var one: Vector3 = room.get_node(stop.behind).global_position
				goal = Vector2(one.x, one.z) - stop.to * 0.95
			var to := goal - Vector2(hero.global_position.x, hero.global_position.z)
			if done[0] or to.length() < stop.get("near", 0.3) and hero.is_on_floor():
				ok = true
				break
			var go: bool = not stop.has("when") or when.execute([], room)
			var to3 := Vector3(to.x, 0, to.y)
			hero.way = to3.normalized() * clampf(to.length() * 1.6, 0.18, 1) if go else Vector3.ZERO
			if stop.has("jump") and not leapt and go:
				hero.jump()
				leapt = true
			await tree.physics_frame
			if each.is_valid():
				each.call()
		if not ok:
			return "never got to step %d %s, stuck at %s" % [i, stop.to, hero.global_position.snappedf(0.01)]
		if done[0]:
			return ""
	hero.way = Vector3.ZERO
	for n in 60:
		if done[0]:
			return ""
		await tree.physics_frame
	return "the way out did not take it"
