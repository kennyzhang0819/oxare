extends RefCounted
# The hero on foot: how high it jumps and what that lets it climb, what it pushes, and every room solved.

const Walks := preload("res://tests/walks.gd")
const STEP := 1.0 / 120

var run: SceneTree


# A room in a physics world of its own, with the hero in it.
class Stage:
	var room: Room
	var hero: Hero
	var tree: SceneTree
	var view := SubViewport.new()

	func _init(t: SceneTree, of: Room, at := Vector3.ZERO) -> void:
		tree = t
		view.own_world_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		tree.root.add_child(view)
		room = of
		view.add_child(room)
		hero = (load("res://hero/hero.tscn") as PackedScene).instantiate()
		view.add_child(hero)
		hero.place(Transform3D(Basis.IDENTITY, at))

	func go(steps: int, way := Vector3.ZERO) -> void:
		for i in steps:
			hero.way = way
			await tree.physics_frame

	func free_all() -> void:
		view.queue_free()


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	var out: Array[Array] = [["hero jumps", jumps], ["hero climbs", climbs], ["hero leaps", leaps], ["hero shoves", shoves], ["lantern on a plate", weighs], ["lantern over an edge", falls], ["hero starts over", starts_over]]
	for id: String in Walks.WALKS:
		out.append(["walk " + id, walks.bind(id)])
	return out


func piece(scene: String, set_to := {}, at := Vector3.ZERO) -> Node3D:
	var out: Node3D = (load("res://pieces/%s.tscn" % scene) as PackedScene).instantiate()
	for key: String in set_to:
		out.set(key, set_to[key])
	out.position = at
	return out


func stage(pieces: Array, at := Vector3.ZERO) -> Stage:
	var room := Room.new()
	for p: Node3D in pieces:
		room.add_child(p)
	return Stage.new(run, room, at)


# Held, a jump goes as high as its dial says; let go at once, not nearly.
func jumps() -> void:
	var high := PackedFloat64Array()
	for hold: int in [120, 3]:
		var s := stage([])
		await s.go(20)
		s.hero.jump()
		var top := 0.0
		for i in 150:
			if i == hold:
				s.hero.end_jump()
			await s.go(1)
			top = maxf(top, s.hero.global_position.y)
		high.push_back(top)
		s.free_all()
	run.result("hero jumps", absf(high[0] - Hero.MOVES.jump_height) < 0.06 and high[1] < 0.75 * high[0], "%.2f high held, %.2f let go" % [high[0], high[1]])


# What it gets up on, from the ground or off a lantern: rooms are built on these.
func climbs() -> void:
	var made := PackedStringArray()
	var ok := true
	for c: Array in [[1.2, false, true], [1.55, false, true], [1.75, false, false], [2.4, false, false], [2.4, true, true], [2.8, true, false]]:
		var parts: Array = [piece("room/wall", {"size": Vector3(4, c[0], 4)}, Vector3(0, 0, -4))]
		if c[1]:
			parts.append(piece("room/lantern", {}, Vector3(0, 0, -1.3)))
		var s := stage(parts, Vector3(0, 0, 1.0 if c[1] else -0.9))
		await s.go(40)
		for leap in 2 if c[1] else 1:
			var to := Vector3(0, 0, -1.3 if c[1] and leap == 0 else -4.0)
			s.hero.jump()
			for i in 110:
				var off := to - s.hero.global_position
				off.y = 0
				await s.go(1, off.normalized() * clampf(off.length() * 2, 0, 1))
		var up: bool = s.hero.global_position.y > c[0] - 0.05
		ok = ok and up == c[2]
		made.append("%.1f%s %s" % [c[0], " off a lantern" if c[1] else "", "yes" if up else "no"])
		s.free_all()
	run.result("hero climbs", ok, ", ".join(made))


# From wall to wall: what has to keep it out stands further off than this.
func leaps() -> void:
	var over := PackedStringArray()
	for gap: float in [4.0, 6.0]:
		var got := false
		for late: float in [0.0, 0.3, 0.6, 0.8]:
			var s := stage([piece("room/wall", {"size": Vector3(4, 2.8, 6)}, Vector3(0, 0, 3)), piece("room/wall", {"size": Vector3(4, 2.8, 4)}, Vector3(0, 0, -gap - 2))], Vector3(0, 2.82, 3))
			await s.go(10)
			var leapt := false
			for i in 200:
				if not leapt and s.hero.global_position.z < -late:
					s.hero.jump()
					leapt = true
				await s.go(1, Vector3.FORWARD if s.hero.global_position.z > -gap - 1.2 else Vector3.ZERO)
			got = got or s.hero.is_on_floor() and s.hero.global_position.y > 2.7
			s.free_all()
		over.append("%.0f %s" % [gap, "yes" if got else "no"])
	run.result("hero leaps", over == PackedStringArray(["4 yes", "6 no"]), ", ".join(over))


func shoves() -> void:
	var one: Lantern = piece("room/lantern", {}, Vector3(0, 0, -1.2))
	var s := stage([one])
	await s.go(20)
	await s.go(240, Vector3.FORWARD)
	var went := -1.2 - one.global_position.z
	var turned := one.global_basis.get_euler().length()
	s.free_all()
	run.result("hero shoves", went > 2.5 and turned < 0.01, "a lantern slid %.2f in 2 s, turned %.3f" % [went, turned])


# Pushed onto a plate and left there it comes to its middle and keeps it lit; pushed on, it goes off it again.
func weighs() -> void:
	var one: Lantern = piece("room/lantern", {}, Vector3(0, 0, -1.2))
	var plate: Plate = piece("interactables/plate", {"stays": Plate.Stays.WHILE_PRESSED, "size": Vector2(1.8, 1.8)}, Vector3(0, 0, -4))
	var s := stage([one, plate])
	await s.go(20)
	while one.global_position.z > -3.6:
		await s.go(1, Vector3.FORWARD)
	await s.go(90, Vector3.BACK)
	var off := Vector2(one.global_position.x, one.global_position.z + 4).length()
	var lit := plate.power
	await s.go(330, Vector3.FORWARD)
	var out := plate.power
	var far := one.global_position.z
	s.free_all()
	run.result("lantern on a plate", off < 0.05 and lit == 1 and out == 0 and far < -5.4, "%.2f off its middle, lit %s, pushed on to %.2f" % [off, lit == 1, far])


# Off a ledge it lands clear of it, with room to get in behind it.
func falls() -> void:
	var one: Lantern = piece("room/lantern", {}, Vector3(0, 2.4, -1.2))
	var s := stage([piece("room/wall", {"size": Vector3(4, 2.4, 4)}), one], Vector3(0, 2.4, 0.5))
	await s.go(20)
	await s.go(480, Vector3.FORWARD)
	var at := one.global_position
	s.free_all()
	run.result("lantern over an edge", at.y < 0.05 and at.z < -3.1 and absf(at.x) < 0.1, "at %s" % at.snappedf(0.01))


# Asked to, it is back at the start, and the lanterns where they began.
func starts_over() -> void:
	var one: Lantern = piece("room/lantern", {}, Vector3(0, 0, -1.2))
	var s := stage([one])
	await s.go(20)
	await s.go(200, Vector3.FORWARD)
	var went := one.global_position.z < -2
	s.hero.fell_out()
	await s.go(30)
	var ok := s.hero.global_position.length() < 0.05 and one.global_position.distance_to(Vector3(0, 0, -1.2)) < 0.1
	s.free_all()
	run.result("hero starts over", went and ok, "back at the start, the lantern where it began")


func walks(id: String) -> void:
	var room: Room = (load("res://levels/%s.tscn" % id) as PackedScene).instantiate()
	var s := Stage.new(run, room, Vector3.ZERO)
	s.hero.place(room.start_place())
	await s.go(40)
	var steps := [0]
	var wrong: String = await Walks.walk(run, room, s.hero, Walks.WALKS[id], func() -> void: steps[0] += 1)
	var got := "%d of %d stars" % [room.got, room.stars]
	s.free_all()
	run.result("walk %s" % id, wrong == "", "solved in %.1f s, %s" % [steps[0] * STEP, got] if wrong == "" else wrong)
