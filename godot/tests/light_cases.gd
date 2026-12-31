extends RefCounted
# What runs on light: lamps, plates and winches make it, wires carry it, machines run on it. And the cord, which flings.

const World := preload("res://tests/world.gd")
const R := Ball.RADIUS

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	return [["lamps open the goal", lamps], ["lamp brings the ball back", brings_back], ["plate for good", plate.bind(Plate.Stays.FOR_GOOD)], ["plate while pressed", plate.bind(Plate.Stays.WHILE_PRESSED)], ["plate for a while", plate.bind(Plate.Stays.FOR_A_WHILE)],
		["plate held by a cell", cell], ["cell stays down", stays_down], ["wire takes its time", wire], ["shutter", shutter], ["span", span], ["rig carries", rig], ["winch locks", winch.bind(0.0)], ["winch runs back", winch.bind(1.0)], ["winch goes either way", either_way], ["cord flings", cord], ["cord catches", catches], ["crane", crane]]


func piece(scene: String, set_to := {}, at := Vector3.ZERO) -> Node3D:
	var out: Node3D = (load("res://pieces/%s.tscn" % scene) as PackedScene).instantiate()
	for key: String in set_to:
		out.set(key, set_to[key])
	out.position = at
	return out


func world(pieces: Array, from: Vector3) -> World:
	var level := Level.new()
	for p: Node3D in pieces:
		level.add_child(p)
	return World.new(run, level, from)


func slab(size := Vector2(12, 30), at := Vector3.ZERO) -> Node3D:
	return piece("platforms/slab", {"size": size}, at)


# Light for a machine, straight from here.
func power(machine: Machine, level: float) -> void:
	machine.feed(self, level)


func lamps() -> void:
	var goal: Goal = piece("marks/goal", {}, Vector3(4, 0, 0))
	var w := world([slab(), goal, piece("interactables/lamp", {}, Vector3(0, 0, 2)), piece("interactables/lamp", {}, Vector3(0, 0, -6))], Vector3(0, 0, 8))
	await w.go(60)
	var shut := not goal.is_open()
	while w.ball.z > 0:
		await w.step(1)
	var half := w.level.lit == 1 and not goal.is_open()
	while w.ball.z > -8:
		await w.step(1)
	await w.go(120)
	var ok := shut and half and w.level.lit == 2 and goal.is_open() and goal._beam.monitoring
	w.free_world()
	run.result("lamps open the goal", ok, "shut at first %s, still with one lit %s" % [shut, half])


# Fallen after it lit one, the ball is back in its ring.
func brings_back() -> void:
	var w := world([slab(), piece("marks/goal", {}, Vector3(4, 0, 0)), piece("interactables/lamp", {}, Vector3(0, 0, -6))], Vector3(0, 0, 4))
	while w.ball.z > -9:
		await w.step(1)
	w.node.fell_out()
	await w.go(120)
	var at := w.ball
	w.free_world()
	run.result("lamp brings the ball back", at.distance_to(Vector3(0, R, -6)) < 0.1, "back at %s" % at.snappedf(0.01))


# Rolled over at full speed, it lights; and then stays, goes out at once, or goes out when its time is up.
func plate(stays: Plate.Stays) -> void:
	var p: Plate = piece("interactables/plate", {"stays": stays, "seconds": 1.5})
	var w := world([slab(), p], Vector3(0, 0, 8))
	while w.ball.z > -1.6:
		await w.step(1)
	var on := p.power
	var held := 0
	while p.power and held < 600:
		held += 1
		await w.step(0)
	w.free_world()
	var name: String = {Plate.Stays.FOR_GOOD: "for good", Plate.Stays.WHILE_PRESSED: "while pressed", Plate.Stays.FOR_A_WHILE: "for a while"}[stays]
	var ok: bool = {Plate.Stays.FOR_GOOD: on == 1 and held == 600, Plate.Stays.WHILE_PRESSED: on == 0, Plate.Stays.FOR_A_WHILE: on == 1 and absf(held * World.STEP - 1.5) < 0.4}[stays]
	run.result("plate " + name, ok, "lit once passed %s, went out %.2f s on" % [on == 1, held * World.STEP])


# Shoved onto it, a cell comes to rest on it and keeps it lit.
func cell() -> void:
	var p: Plate = piece("interactables/plate", {"stays": Plate.Stays.WHILE_PRESSED, "size": Vector2(2.2, 2.2)}, Vector3(0, 0, -3))
	var c: Cell = piece("interactables/cell", {}, Vector3(0, 0, 2))
	var w := world([slab(), p, c], Vector3(0, 0, 5))
	await w.go(60)
	while c.global_position.z > -2.6 and w.ball.z > -6:
		await w.step(0.5)
	await w.go(240, 1, 0, 1)
	var off := Vector2(c.global_position.x, c.global_position.z + 3).length()
	var on := p.power
	w.free_world()
	run.result("plate held by a cell", on == 1 and off < 0.4, "lit %s, cell %.2f off its middle" % [on == 1, off])


# Fallen from where it began onto a lower deck, and then off that one, it is back on the lower one.
func stays_down() -> void:
	var c: Cell = piece("interactables/cell", {}, Vector3(0, 0, 0))
	var w := world([slab(Vector2(6, 6)), slab(Vector2(10, 10), Vector3(0, -4, -8)), c], Vector3(2.5, 0, 2.5))
	await w.go(30)
	c.linear_velocity = Vector3(0, 0, -6)
	await w.go(600)
	var landed := c.global_position
	c.linear_velocity = Vector3(0, 0, -16)
	while c.global_position.y > -9:
		await w.go(1)
	c.fell_out()
	await w.go(60)
	var back := c.global_position
	w.free_world()
	run.result("cell stays down", landed.y > -4.1 and landed.y < -2.8 and back.distance_to(landed) < 0.1, "landed at %s, back at %s" % [landed.snappedf(0.01), back.snappedf(0.01)])


# Light takes its time down a wire, and is gone from all of it at once.
func wire() -> void:
	var p: Plate = piece("interactables/plate", {"stays": Plate.Stays.FOR_A_WHILE, "seconds": 3.0})
	var m: Shutter = piece("machines/shutter", {}, Vector3(0, 0, -12))
	var c := Curve3D.new()
	for v: Vector3 in [Vector3(-3, 0, 0), Vector3(-3, 0, -8), Vector3(-3, 0, -16)]:
		c.add_point(v)
	var cable: Wire = piece("interactables/wire", {"curve": c, "from": p, "to": [m] as Array[Node3D]})
	var w := world([slab(), p, m, cable], Vector3(0, 0, 0))
	while p.power == 0:
		await w.step()
	var took := 0
	while m.power == 0 and took < 600:
		took += 1
		await w.step(0.3, 1, 0)
	while p.power:
		await w.step()
	await w.step()
	await w.step()
	var gone := m.power == 0
	w.free_world()
	run.result("wire takes its time", absf(took * World.STEP - 1.0) < 0.1 and gone, "16 units in %.2f s, gone with the plate %s" % [took * World.STEP, gone])


func shutter() -> void:
	var m: Shutter = piece("machines/shutter", {"size": Vector2(12, 1.8)})
	var w := world([slab(), m], Vector3(0, 0, 6))
	await w.go(240, 1)
	var held := w.ball.z
	power(m, 1)
	await w.go(120)
	var off := 0.0
	while w.ball.z > -3:
		await w.step(1)
		off = maxf(off, absf(w.ball.y - R))
	w.free_world()
	run.result("shutter", held > 0.5 and held < 0.8 and off < 0.03, "held the ball at %.2f shut, %.4f off the level over it open" % [held, off])


# Without light the ball falls through where it will be; with it, it rolls across as over a floor.
func span() -> void:
	for lit: bool in [false, true]:
		var m: Span = piece("machines/span", {"size": Vector2(3, 6)}, Vector3(0, 0, -3))
		var w := world([slab(Vector2(8, 10), Vector3(0, 0, 5)), m, slab(Vector2(8, 10), Vector3(0, 0, -11))], Vector3(0, 0, 4))
		power(m, 1 if lit else 0)
		await w.go(150)
		var off := 0.0
		for i in 360:
			await w.step(1)
			off = maxf(off, absf(w.ball.y - R))
			if w.ball.z < -8 or w.ball.y < -3:
				break
		var y := w.ball.y
		w.free_world()
		if lit:
			run.result("span", off < 0.05, "ball strayed %.4f crossing it" % off)
		elif y > -3:
			run.result("span", false, "the ball crossed it without light")
			return


func rig() -> void:
	var m: Rig = piece("machines/rig", {"shift": Vector3(0, 3, 0), "seconds": 2.0})
	m.add_child(slab(Vector2(6, 6)))
	var w := world([m], Vector3(0, 0, 0))
	await w.go(60)
	power(m, 1)
	await w.go(360)
	var up := w.ball
	power(m, 0)
	await w.go(360)
	var down := w.ball
	w.free_world()
	run.result("rig carries", up.distance_to(Vector3(0, 3 + R, 0)) < 0.1 and down.distance_to(Vector3(0, R, 0)) < 0.1, "ball ridden up to %s and down to %s" % [up.snappedf(0.01), down.snappedf(0.01)])


# The ball goes round it, one way or the other, until it is wound so far.
func wind(w: World, m: Winch, to: float, side := 1.0) -> void:
	for i in 960:
		if m.power >= to:
			break
		var off := Vector2(w.ball.x, w.ball.z)
		var way := Vector2(off.y, -off.x).normalized() * 3 * side + off.normalized() * (2.1 - off.length()) * 9
		var push := (way - Vector2(w.speed.x, w.speed.z)) * 1.2
		await w.step(clampf(push.length(), 0, 1), push.x, push.y)


# Begun one way it can still be wound the other.
func either_way() -> void:
	var m: Winch = piece("interactables/winch", {"turns": 0.5})
	var w := world([slab(Vector2(14, 14)), m], Vector3(1.9, 0, 1.2))
	await w.go(30)
	await wind(w, m, 0.3, -1)
	var one := m._wound
	await wind(w, m, 0.0, 1)
	for i in 960:
		if m._wound > 0:
			break
		await wind(w, m, 2, 1)
	await wind(w, m, 1, 1)
	var other := m._wound
	w.free_world()
	run.result("winch goes either way", one < -0.5 and other > PI - 0.01, "%.2f one way, then %.2f the other" % [one, other])


# Pushed round by the ball it winds; then it stays, or holds a while and runs back.
func winch(back: float) -> void:
	var m: Winch = piece("interactables/winch", {"turns": 0.5, "runs_back": back, "holds": 0.5})
	var w := world([slab(Vector2(14, 14)), m], Vector3(1.9, 0, 1.2))
	await w.go(30)
	await wind(w, m, 1)
	var full := m.power
	for i in 120:
		var off := Vector2(w.ball.x, w.ball.z).normalized()
		await w.step(1, off.x, off.y)
	await w.go(300)
	var left := m.power
	w.free_world()
	run.result("winch " + ("runs back" if back else "locks"), full == 1 and left == (0.0 if back else 1.0), "wound to %.2f, left at %.2f" % [full, left])


# Drawn back for longer it flings harder, faster than the ball ever rolls by itself.
func cord() -> void:
	var fast := PackedFloat64Array()
	for hold: float in [1.0, 2.5]:
		var w := world([slab(Vector2(12, 40)), piece("interactables/cord")], Vector3(0, 0, -1.2))
		await w.go(30)
		await w.go(int(hold / World.STEP), 1, 0, 1)
		var most := 0.0
		for i in 60:
			await w.step(1)
			most = maxf(most, -w.speed.z)
		fast.push_back(most)
		w.free_world()
	run.result("cord flings", fast[1] > 2 * Ball.FEEL.max_speed and fast[0] < fast[1] - 3, "at %.1f after a second, %.1f drawn all the way" % [fast[0], fast[1]])


# Only rolled into, it catches the ball and hands it back slowly.
func catches() -> void:
	var w := world([slab(Vector2(12, 40)), piece("interactables/cord")], Vector3(0, 0, 10))
	while w.ball.z > 1.5:
		await w.step(1)
	var back := 0.0
	var far := INF
	for i in 180:
		await w.step(0)
		back = maxf(back, w.speed.z)
		far = minf(far, w.ball.z)
	w.free_world()
	run.result("cord catches", back > 1 and back < 4 and far > -3.5, "drawn to %.2f, back at %.1f" % [far, back])


# Without light it leaves the ball alone; with it, it takes it across and sets it down.
func crane() -> void:
	var m: Crane = piece("machines/crane", {"to": Vector3(0, 3, -14)})
	var w := world([slab(Vector2(8, 8)), slab(Vector2(8, 8), Vector3(0, 3, -14)), m], Vector3(0, 0, 0))
	await w.go(120)
	var alone := w.ball.distance_to(Vector3(0, R, 0)) < 0.1
	power(m, 1)
	await w.go(900)
	var at := w.ball
	# Gone back to where it began while it is held, it is let go.
	w.ball = Vector3(0, R, 0)
	await w.go(240)
	w.node.go_home()
	await w.go(60)
	var let_go: bool = m._held == null and w.ball.distance_to(Vector3(0, R, 0)) < 1
	w.free_world()
	run.result("crane", alone and let_go and at.distance_to(Vector3(0, 3 + R, -14)) < 0.6, "left it alone without light %s, set it down at %s, let it go home %s" % [alone, at.snappedf(0.01), let_go])
