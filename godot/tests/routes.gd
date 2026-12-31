extends RefCounted
# How each level of the first set can be finished, as stops for a bot to roll the ball through: where in x and z, how
# fast, how near will do, and what in the level to wait for first. A `push` only pushes that way until it gets there, an
# `orbit` goes round a winch until something is so, and `leave` goes straight out from the middle of one.

const ROUTES := {
	"first_light/01_spark": [
		{"to": Vector2(-7, 10.6)}, {"to": Vector2(-10.5, 7)}, {"to": Vector2(-10.5, 0)}, {"to": Vector2(-10.4, -7)}, {"to": Vector2(-8, -9.4)},
		{"to": Vector2(-3.5, -9.2)}, {"to": Vector2(0, -10.6)}, {"to": Vector2(8, -10.8)}, {"to": Vector2(11.8, -8.6)}, {"to": Vector2(11.9, -6.4)},
		{"to": Vector2(9.1, -4.6)}, {"to": Vector2(10.5, 0)}, {"to": Vector2(10.6, 7)}, {"to": Vector2(7, 10.4)}, {"to": Vector2(0, 9.6), "speed": 4.0},
		{"to": Vector2(0, 6.5), "when": "get_node(\"Span\").is_whole()"}, {"to": Vector2(0, -0.5)}],
	"first_light/02_contact": [
		{"to": Vector2(-3, -1.5)}, {"to": Vector2(0, -4.5)}, {"to": Vector2(0, -9), "when": "get_node(\"Shutter\").is_open()"}, {"to": Vector2(0, -13)},
		{"to": Vector2(0, -20.4)}, {"to": Vector2(0, -25.4), "near": 0.4}, {"to": Vector2(1.3, -28.3), "near": 0.4}, {"to": Vector2(0, -31), "near": 0.5}, {"to": Vector2(0, -34.6)}, {"to": Vector2(0, -39), "when": "get_node(\"Shutter2\").is_open()"},
		{"to": Vector2(0, -47)}, {"to": Vector2(-4, -51), "speed": 4.0}, {"to": Vector2(-12.6, -53)}, {"to": Vector2(-13, -49.4)}, {"to": Vector2(-11, -51)},
		{"to": Vector2(0, -51)}, {"to": Vector2(9, -51)}, {"to": Vector2(12.6, -53)}, {"to": Vector2(13, -49.4)}, {"to": Vector2(11, -51)}, {"to": Vector2(4, -51.4)}, {"to": Vector2(0, -54.6)},
		{"to": Vector2(0, -59), "when": "get_node(\"Shutter3\").is_open()"}, {"to": Vector2(0, -62)}],
	"first_light/03_dead_weight": [
		{"to": Vector2(0, 1.75), "speed": 2.0, "near": 0.15}, {"to": Vector2(0, -3.3), "speed": 3.0, "near": 0.3}, {"to": Vector2(2.6, -2.4), "speed": 3.0}, {"to": Vector2(2.6, -6)},
		{"to": Vector2(2.4, -9), "when": "get_node(\"Span\").is_whole()"}, {"to": Vector2(2, -15)}, {"to": Vector2(-3.6, -16)}, {"to": Vector2(0, -17)}, {"to": Vector2(4.4, -18)}, {"to": Vector2(4.6, -20), "speed": 2.0, "near": 0.15},
		{"to": Vector2(-2.4, -20), "speed": 3.0, "near": 0.3}, {"to": Vector2(-1, -22)}, {"to": Vector2(0, -25)}, {"to": Vector2(0, -29.5), "when": "get_node(\"Shutter\").is_open()"},
		{"to": Vector2(0, -31.1), "speed": 2.0, "near": 0.15}, {"to": Vector2(0, -37), "speed": 3.5}, {"to": Vector2(-4.6, -43)}, {"to": Vector2(4.6, -43)}, {"to": Vector2(1, -48)}, {"to": Vector2(0, -52), "when": "get_node(\"Span2\").is_whole()"}, {"to": Vector2(0, -60)}],
	"first_light/04_slingshot": [
		{"push": Vector2(0, 1), "to": Vector2(0, 2.7), "near": 0.35}, {"push": Vector2(0, -1), "to": Vector2(0, -24), "near": 3.0}, {"to": Vector2(0, -28)}, {"to": Vector2(0.4, -31.5), "speed": 3.0, "near": 0.3},
		{"push": Vector2(1, 0), "to": Vector2(3.9, -31.5), "near": 0.35}, {"push": Vector2(-1, 0), "to": Vector2(-20.8, -31.5), "near": 2.0}, {"to": Vector2(-23, -31.5)}, {"to": Vector2(-23.6, -27.5), "speed": 3.0, "near": 0.3},
		{"push": Vector2(-1, 0), "to": Vector2(-27, -27.5), "near": 0.35}, {"push": Vector2(1, 0), "to": Vector2(-1, -27.5), "near": 3.0}, {"to": Vector2(-0.4, -24.5), "speed": 3.0, "near": 0.3},
		{"push": Vector2(-1, 0), "to": Vector2(-3.9, -24.5), "near": 0.35}, {"push": Vector2(1, 0), "to": Vector2(20.8, -24.5), "near": 2.0}, {"to": Vector2(23, -24.5)}, {"to": Vector2(23.6, -28.5), "speed": 3.0, "near": 0.3},
		{"push": Vector2(1, 0), "to": Vector2(27, -28.5), "near": 0.35}, {"push": Vector2(-1, 0), "to": Vector2(1, -28.5), "near": 3.0}, {"to": Vector2(0.6, -28)}, {"to": Vector2(4.4, -27.8), "speed": 4.0, "near": 0.4}, {"to": Vector2(4.6, -33.5)}, {"to": Vector2(4.4, -38), "when": "get_node(\"Span\").is_whole()"}, {"to": Vector2(3.6, -44)}, {"to": Vector2(0.6, -46)}],
	"first_light/05_winch": [
		{"to": Vector2(-3.4, 2)}, {"orbit": Vector2(0, -1.6), "radius": 2.1, "until": "get_node(\"Winch\").power >= 1"}, {"leave": Vector2(0, -1.6)}, {"to": Vector2(3.8, -4)}, {"to": Vector2(0, -5.6), "speed": 3.0}, {"to": Vector2(0, -15)}, {"to": Vector2(3.4, -20)},
		{"to": Vector2(0.6, -19.4)}, {"orbit": Vector2(-3, -22.5), "radius": 2.1, "until": "get_node(\"Winch2\").power >= 1"}, {"leave": Vector2(-3, -22.5)}, {"to": Vector2(1.2, -27.4)}, {"to": Vector2(3, -33), "speed": 6.5},
		{"to": Vector2(3, -33.4), "when": "get_node(\"Rig2/Lift\").global_position.y > 3.97", "near": 0.3, "hold": true}, {"to": Vector2(3.6, -38.4)},
		{"orbit": Vector2(0, -42), "radius": 2.1, "until": "get_node(\"Winch3\").power >= 1"}, {"leave": Vector2(0, -42)}, {"to": Vector2(-3.6, -45)}, {"to": Vector2(-5, -42)}, {"to": Vector2(-9.7, -42)}, {"to": Vector2(-5, -42)}, {"to": Vector2(-3.8, -45)}, {"to": Vector2(3.8, -45)}, {"to": Vector2(5, -42), "speed": 3.0},
		{"to": Vector2(9.7, -42), "when": "get_node(\"Winch3\").power == 0"}, {"to": Vector2(5, -42)}, {"to": Vector2(3.8, -45.4)}, {"to": Vector2(0, -47.8)}],
	"first_light/06_the_works": [
		{"to": Vector2(-1.4, 3)}, {"orbit": Vector2(-4.6, 4.6), "radius": 2.1, "until": "get_node(\"Winch\").power >= 1"}, {"leave": Vector2(-4.6, 4.6)}, {"to": Vector2(-5.5, 0.4)}, {"to": Vector2(-7, 0)}, {"to": Vector2(-17.5, 0)},
		{"to": Vector2(-19.4, 0), "near": 0.4}, {"to": Vector2(-19.6, 3.8)}, {"to": Vector2(-24, 4.4), "speed": 6.8, "when": "absf(sin(get_node(\"Sweeper/Bar\").rotation.y)) < 0.5"}, {"to": Vector2(-29.2, 0)},
		{"to": Vector2(-28.6, 3.8)}, {"to": Vector2(-24, 4.4), "speed": 6.8, "when": "absf(sin(get_node(\"Sweeper/Bar\").rotation.y)) < 0.5"}, {"to": Vector2(-19.4, 1)}, {"to": Vector2(-17.5, 0)}, {"to": Vector2(-7, 0)},
		{"to": Vector2(3, -1.6)}, {"to": Vector2(4.8, -0.7), "speed": 2.0, "near": 0.15}, {"to": Vector2(4.8, 4.2), "speed": 3.0, "near": 0.35}, {"to": Vector2(2.6, 4)}, {"to": Vector2(0, 6.8)}, {"to": Vector2(0, 10), "when": "get_node(\"Span\").is_whole()"},
		{"to": Vector2(-1.2, 17)}, {"to": Vector2(-0.6, 20.6)}, {"to": Vector2(2.5, 20.8), "speed": 3.0, "near": 0.25}, {"push": Vector2(0, -1), "to": Vector2(2.5, 16.7), "near": 0.35}, {"push": Vector2(0, 1), "to": Vector2(2.5, 41), "near": 2.0},
		{"to": Vector2(2.5, 43)}, {"to": Vector2(-2.5, 43.6), "speed": 3.0, "near": 0.25}, {"push": Vector2(0, 1), "to": Vector2(-2.5, 47), "near": 0.35}, {"push": Vector2(0, -1), "to": Vector2(-2.5, 22), "near": 3.0},
		{"to": Vector2(-1.2, 17)}, {"to": Vector2(0, 14.6)}, {"to": Vector2(0, 7)}, {"to": Vector2(2.6, 1)}, {"to": Vector2(7.4, 0), "near": 0.5},
		{"to": Vector2(11.4, 0), "near": 0.3, "when": "get_node(\"Press1/Block\").position.y < 0.1"}, {"to": Vector2(14.2, 0), "near": 0.3, "when": "get_node(\"Press2/Block\").position.y < 0.1"}, {"to": Vector2(17.1, 0), "near": 0.3, "when": "get_node(\"Press3/Block\").position.y < 0.1"},
		{"to": Vector2(19.4, 0), "near": 0.3, "when": "get_node(\"Lift/Block\").position.y < 0.1"}, {"to": Vector2(22.6, 0), "when": "get_node(\"Lift/Block\").position.y > 2.45"}, {"to": Vector2(26, 0)}, {"to": Vector2(22, 0)}, {"to": Vector2(17.2, 0), "near": 0.4},
		{"to": Vector2(14.2, 0), "near": 0.3, "when": "get_node(\"Press3/Block\").position.y < 0.1"}, {"to": Vector2(11.4, 0), "near": 0.3, "when": "get_node(\"Press2/Block\").position.y < 0.1"}, {"to": Vector2(8, 0), "near": 0.5, "when": "get_node(\"Press1/Block\").position.y < 0.1"},
		{"to": Vector2(3, -3.4)}, {"to": Vector2(0, -4.6), "speed": 3.0, "near": 0.3}, {"to": Vector2(0, -19), "speed": 0.5}, {"to": Vector2(0, -22.2)}],
}


# Rolls `ball` along the stops, one physics step at a time. The names of the stops it did not reach come back, none if all
# went well. `step` is called after every step.
static func roll(tree: SceneTree, level: Level, ball: Ball, stops: Array, step := Callable()) -> String:
	var done := [false]
	level.finished.connect(func() -> void: done[0] = true)
	var bottom := level.bounds().position.y - 3
	for i in stops.size():
		var stop: Dictionary = stops[i]
		var when := Expression.new()
		if stop.has("when"):
			when.parse(stop.when)
		var until := Expression.new()
		if stop.has("until"):
			until.parse(stop.until)
		var ok := false
		for n in 120 * 30:
			var at := Vector2(ball.global_position.x, ball.global_position.z)
			var to: Vector2 = stop.get("to", Vector2.INF) - at
			if stop.has("leave"):
				to = at - (stop.leave as Vector2)
				if to.length() > 3.4:
					ok = true
					break
				to = to.normalized() * 4
			if done[0] or to.length() < stop.get("near", 0.7) and not (stop.has("hold") and not when.execute([], level)) or stop.has("until") and until.execute([], level):
				ok = true
				break
			var push := Vector2.ZERO
			if stop.has("orbit"):
				# Round it, anticlockwise from above.
				var off: Vector2 = at - stop.orbit
				var radius: float = stop.radius
				var way := Vector2(off.y, -off.x).normalized() * 3.0 + off.normalized() * (radius - off.length()) * 9.0
				push = (way - Vector2(ball.linear_velocity.x, ball.linear_velocity.z)) * 1.2
			elif stop.has("push"):
				push = (stop.push as Vector2)
			else:
				var want := to.normalized() * minf(stop.get("speed", 5.5), to.length() * 2.5 + 0.8)
				if stop.has("when") and not when.execute([], level):
					want = Vector2.ZERO
				push = (want - Vector2(ball.linear_velocity.x, ball.linear_velocity.z)) * 1.2
			if push:
				ball.heading = atan2(-push.x, -push.y)
			ball.throttle = clampf(push.length(), 0, 1)
			await tree.physics_frame
			if step.is_valid():
				step.call()
			if ball.global_position.y < bottom:
				return "fell on the way to stop %d %s" % [i, stop.get("to")]
		if not ok:
			return "never got to stop %d %s, stuck at %s" % [i, stop.get("to"), ball.global_position.snapped(Vector3.ONE * 0.01)]
		if done[0]:
			break
	for n in 240:
		if done[0]:
			return ""
		await tree.physics_frame
	return "the goal did not open"
