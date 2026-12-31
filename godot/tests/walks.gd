extends RefCounted
# How each room can be solved, as steps for a bot on foot: where to go in x and z, with a `jump` to get there or not, when
# (an expression on the room), and what to `do` there, use or echo.

const WALKS := {
	"dusk/01_arrival": [
		{"to": Vector2(-1.8, 2.6)}, {"to": Vector2(3.6, 0.2)}, {"to": Vector2(4, -2.6), "jump": true}, {"to": Vector2(4, -5.6), "jump": true}, {"to": Vector2(2.9, -5.6)}, {"to": Vector2(-1.7, -5.6), "jump": true},
		{"to": Vector2(-1.7, -9)}, {"to": Vector2(0, -10.5)}, {"to": Vector2(0, -12.8)}],
	"dusk/02_weight": [
		{"to": Vector2(3.6, 5.8)}, {"do": "use"}, {"to": Vector2(-5.2, 3.7)}, {"to": Vector2(-5.55, 3.6), "near": 0.12}, {"do": "use"}, {"to": Vector2(-3.6, 1.6)}, {"to": Vector2(-2.6, 1.2), "when": "get_node(\"CourtGate\").is_open()"}, {"to": Vector2(-2.6, -4.2)},
		{"to": Vector2(-2.6, 1.4)}, {"to": Vector2(-5.2, 3.6)}, {"do": "use"}, {"to": Vector2(7.2, 1.8)}, {"to": Vector2(9, 1), "near": 0.2}, {"to": Vector2(9, 0.6), "near": 0.15}, {"do": "use"}, {"to": Vector2(9, 1.4)},
		{"to": Vector2(9, -0.4), "jump": true}, {"to": Vector2(9, -2.4), "jump": true}, {"to": Vector2(6.8, -4.4)}, {"to": Vector2(4.4, -9)}, {"to": Vector2(4.4, -12.6)}],
	"dusk/03_echo": [
		{"to": Vector2(-8.6, 4)}, {"do": "echo"}, {"to": Vector2(-5.4, 1.6)}, {"to": Vector2(-5.4, -4), "when": "get_node(\"LeftGate\").is_open()"}, {"do": "echo"}, {"to": Vector2(0, 5)}, {"to": Vector2(8.6, 4)}, {"do": "echo"},
		{"to": Vector2(5.6, 1.6)}, {"to": Vector2(5.6, -3.3), "when": "get_node(\"RightGate\").is_open()"}, {"do": "use"}, {"do": "echo"}, {"to": Vector2(10.4, 1)}, {"to": Vector2(10, -8)}, {"to": Vector2(7.2, -10.8), "near": 0.15}, {"do": "use"}, {"to": Vector2(7.2, -10)},
		{"to": Vector2(7.2, -11.8), "jump": true}, {"to": Vector2(7.2, -14.6), "jump": true}, {"to": Vector2(4.4, -13)}, {"to": Vector2(0.4, -10.4)}, {"to": Vector2(0.2, -13.6)}],
	"dusk/04_the_way_back": [
		{"to": Vector2(0, 5)}, {"do": "echo"}, {"to": Vector2(-6.6, 6.2)}, {"to": Vector2(-6.6, 3.4), "jump": true}, {"to": Vector2(-6.6, 0.9), "jump": true}, {"to": Vector2(-6.6, -2.6), "jump": true}, {"to": Vector2(-5.2, -5.4)}, {"to": Vector2(-6.8, -4.6)},
		{"do": "use"}, {"do": "echo"}, {"to": Vector2(1.6, 4)}, {"to": Vector2(1.9, 4), "near": 0.12}, {"do": "use"}, {"to": Vector2(3.2, 6)}, {"to": Vector2(10, 4)}, {"do": "echo"}, {"to": Vector2(6.6, 1.6)},
		{"to": Vector2(6.6, -4.6), "when": "get_node(\"CourtGate\").is_open()"}, {"to": Vector2(6.6, 1.2)}, {"to": Vector2(1.6, 0.6)}, {"to": Vector2(0, -9)}, {"to": Vector2(0, -12.6)}],
	"dusk/05_through": [
		{"to": Vector2(-5.4, 8)}, {"do": "use"}, {"to": Vector2(-12.4, 4.4)}, {"do": "echo"}, {"to": Vector2(-9.4, 1.6)}, {"to": Vector2(-9.4, -3.3), "near": 0.12, "when": "get_node(\"FirstGate\").is_open()"}, {"do": "use"}, {"do": "echo"},
		{"to": Vector2(-6, 3)}, {"to": Vector2(0, 1.6)}, {"to": Vector2(0, -4.6), "when": "get_node(\"SecondGate\").is_open()"}, {"do": "echo"}, {"to": Vector2(0, 1.4)}, {"to": Vector2(9.4, 1.6)}, {"to": Vector2(9.4, -4.4), "when": "get_node(\"ThirdGate\").is_open()"},
		{"to": Vector2(9.4, 1.4)}, {"to": Vector2(4.7, 1.4)}, {"to": Vector2(4.7, -9)}, {"to": Vector2(0, -12)}, {"to": Vector2(0, -14.5)}],
}


# Walks the hero through the steps, one physics step at a time. What went wrong comes back, nothing if all went well.
static func walk(tree: SceneTree, room: Room, hero: Hero, steps: Array, each := Callable()) -> String:
	var done := [false]
	room.finished.connect(func() -> void: done[0] = true)
	for i in steps.size():
		var stop: Dictionary = steps[i]
		if stop.has("do"):
			hero.way = Vector3.ZERO
			var had: Array = [hero.held, hero.left]
			hero.call(stop.do)
			if had == [hero.held, hero.left]:
				return "could not %s at step %d, at %s" % [stop.do, i, hero.global_position.snappedf(0.01)]
			for n in 30:
				await tree.physics_frame
				if each.is_valid():
					each.call()
			continue
		var when := Expression.new()
		if stop.has("when"):
			when.parse(stop.when)
		var leapt := false
		var ok := false
		for n in 120 * 15:
			var to: Vector2 = stop.to - Vector2(hero.global_position.x, hero.global_position.z)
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
