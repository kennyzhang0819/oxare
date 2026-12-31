extends RefCounted
# The machines and moving platforms made for the Godot version: each does what it says, and lets the ball roll as it should.

const World := preload("res://tests/world.gd")
const R := Ball.RADIUS

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	return [["piston flush", piston_flush], ["piston lifts", piston_lifts], ["piston blocks", piston_blocks], ["pendulum", pendulum], ["turnstile", turnstile], ["posts", posts], ["grating", surface.bind(Slab.Surface.GRATING)], ["slats", surface.bind(Slab.Surface.SLATS)], ["chute", chute], ["roller", roller], ["turntable", turntable], ["balance plate", balance_plate], ["drop plate", drop_plate], ["booster", booster], ["booster from the side", booster_aside], ["booster backwards", booster_backwards], ["booster shoots a cage", booster_cage], ["shapes", shapes]]


# A piece from its scene, set up as told.
func piece(scene: String, set_to := {}, at := Vector3.ZERO) -> Node3D:
	var out: Node3D = (load("res://pieces/%s.tscn" % scene) as PackedScene).instantiate()
	for key: String in set_to:
		out.set(key, set_to[key])
	out.position = at
	return out


# A level of these, with the ball set down at `from` on a surface.
func world(pieces: Array, from: Vector3) -> World:
	var level := Level.new()
	for p: Node3D in pieces:
		level.add_child(p)
	return World.new(run, level, from)


func slab(size := Vector2(10, 12)) -> Node3D:
	return piece("platforms/slab", {"size": size})


# Sunk, it is no bump.
func piston_flush() -> void:
	var w := world([slab(), piece("obstacles/piston", {"down": 30.0})], Vector3(0, 0, 4))
	await w.go(60)
	var off := 0.0
	while w.ball.z > -4:
		await w.step(1)
		off = maxf(off, absf(w.ball.y - R))
	w.free_world()
	run.result("piston flush", off < 0.01, "ball strayed %.4f crossing it" % off)


func piston_lifts() -> void:
	var w := world([slab(), piece("obstacles/piston", {"down": 0.5, "up": 3.0, "rise": 1.5})], Vector3.ZERO)
	await w.go(360)
	var y := w.ball.y
	w.free_world()
	run.result("piston lifts", absf(y - R - 1.5) < 0.03, "ball rests %.3f up on it, want 1.5" % (y - R))


func piston_blocks() -> void:
	var w := world([slab(), piece("obstacles/piston", {"down": 0.2, "up": 30.0, "head_start": 2.0})], Vector3(0, 0, 4))
	await w.go(60)
	await w.go(240, 1)
	var z := w.ball.z
	w.free_world()
	run.result("piston blocks", absf(z - 1 - R) < 0.05, "ball stopped at z %.3f, want %.1f" % [z, 1 + R])


func pendulum() -> void:
	var w := world([slab(), piece("obstacles/pendulum", {"head_start": 0.75})], Vector3.ZERO)
	var arm: Node3D = w.piece("Pendulum").get_node(^"Arm")
	var most := 0.0
	var away := 0.0
	for i in 360:
		await w.step()
		most = maxf(most, absf(rad_to_deg(arm.rotation.z)))
		away = maxf(away, absf(w.ball.x))
	w.free_world()
	run.result("pendulum", absf(most - 42) < 0.5 and away > 3, "swung %.1f degrees, ball knocked %.1f away" % [most, away])


# Pushed off its middle a panel gives way, and the wheel neither lifts nor leans.
func turnstile() -> void:
	var w := world([slab(), piece("obstacles/turnstile")], Vector3(1.4, 0, 4))
	var wheel: RigidBody3D = w.piece("Turnstile").wheel
	await w.go(60)
	var strayed := 0.0
	for i in 480:
		await w.step(1)
		strayed = maxf(strayed, wheel.global_position.length() + wheel.global_basis.y.distance_to(Vector3.UP))
		if w.ball.z < -4:
			break
	var z := w.ball.z
	var turned := absf(wheel.rotation.y)
	w.free_world()
	run.result("turnstile", z < -4 and strayed < 0.001, "ball got to z %.1f, wheel turned %.2f, strayed %.5f" % [z, turned, strayed])


func posts() -> void:
	var field: Posts = piece("obstacles/posts")
	var w := world([slab(), field], Vector3(0.9, 0, 4.5))
	var at := field.places()
	await w.go(60)
	var near := INF
	for i in 300:
		await w.step(1)
		for p in at:
			near = minf(near, Vector2(w.ball.x - p.x, w.ball.z - p.z).length())
	w.free_world()
	run.result("posts", at.size() == 11 and near > Posts.RADIUS + R - 0.03 and near < Posts.RADIUS + R + 0.1, "%d posts, ball came %.3f from one's middle" % [at.size(), near])


# Whatever fills a slab, the ball rolls on it as on plates.
func surface(which: Slab.Surface) -> void:
	var s := slab()
	s.surface = which
	var w := world([s], Vector3(0.3, 0, 5))
	await w.go(60)
	var off := 0.0
	while w.ball.z > -5:
		await w.step(1)
		off = maxf(off, absf(w.ball.y - R))
	var open: bool = s._is_open()
	w.free_world()
	run.result(Slab.Surface.find_key(which).to_lower(), open and off < 0.005, "ball strayed %.4f" % off)


# Down a bend with no steering: it rides up the side and stays in.
func chute() -> void:
	var c: Chute = piece("rails/chute", {"corner_radius": 5.0}, Vector3(0, 0, -4))
	c.curve = Curve3D.new()
	for v: Vector3 in [Vector3.ZERO, Vector3(0, -1.5, -10), Vector3(12, -3, -10)]:
		c.curve.add_point(v)
	var w := world([slab(), c], Vector3(0, 0, 2))
	var line := c.curve.get_baked_points()
	await w.go(60)
	var worst := 0.0
	var end := false
	for i in 900:
		var way := Vector3(0, 0, -1) if w.ball.z > -9 else Vector3(1, 0, 0)
		await w.step(0.6, way.x, way.z)
		if w.ball.x > 11:
			end = true
			break
		if w.ball.z < -5:
			worst = maxf(worst, w.ball.y - c.curve.sample_baked(c.curve.get_closest_offset(w.ball - c.position)).y)
	w.free_world()
	run.result("chute", end and worst < Chute.RADIUS and line.size() > 2, "%s its far end, up to %.2f over its floor" % ["reached" if end else "never reached", worst])


func roller() -> void:
	var out := PackedFloat64Array()
	for speed: float in [2.0, -2.0]:
		var w := world([piece("platforms/roller", {"speed": speed})], Vector3.ZERO)
		await w.go(45)
		out.push_back(w.ball.x)
		w.free_world()
	run.result("roller", out[0] > 0.1 and out[1] < -0.1, "carried the ball to x %.2f and %.2f" % [out[0], out[1]])


func turntable() -> void:
	var w := world([piece("platforms/turntable", {"speed": 1.0})], Vector3(0, 0, -2.5))
	await w.go(120)
	var turned := atan2(-w.ball.x, -w.ball.z)
	var flat := absf(w.ball.y - R)
	w.free_world()
	run.result("turntable", turned > 0.4 and turned < 1.05 and flat < 0.01, "took the ball round by %.2f in a second" % turned)


func balance_plate() -> void:
	var p: BalancePlate = piece("platforms/balance_plate")
	var w := world([p], Vector3(p.radius / 2, 0, 0))
	# Held there by friction only for a moment, so read while it is still about halfway out.
	var lean := 0.0
	for i in 90:
		await w.step(-1 if w.ball.x > 1.6 else 0, 1, 0)
		lean = maxf(lean, rad_to_deg(asin(p.plate.global_basis.y.x)))
	w.ball = Vector3(30, 0, 0)
	await w.go(240)
	var rest := rad_to_deg(p.plate.global_basis.y.angle_to(Vector3.UP))
	w.free_world()
	run.result("balance plate", lean > 5 and lean < 25 and rest < 0.2, "leaned %.1f degrees to the ball, %.2f without it" % [lean, rest])


func drop_plate() -> void:
	var p: DropPlate = piece("platforms/drop_plate", {"holds": 0.5, "away": 1.0})
	var other: DropPlate = piece("platforms/drop_plate", {}, Vector3(10, 0, 0))
	var w := world([p, other], Vector3.ZERO)
	var plate: Node3D = p.get_node(^"Plate")
	await w.go(50)
	var held := absf(plate.position.y) < 0.001
	await w.go(150)
	var fell := w.ball.y < -1 and plate.position.y < -1
	w.ball = Vector3(0, 0, 30)
	await w.go(360)
	var back: bool = plate.position.length() < 0.001 and other.get_node(^"Plate").position == Vector3.ZERO
	w.free_world()
	run.result("drop plate", held and fell and back, "held %s, fell %s, came back %s" % [held, fell, back])


# Rolled into it slowly, the ball leaves it at its speed, rolling and not slipping.
func booster() -> void:
	var w := world([slab(Vector2(8, 24)), piece("launchers/booster", {"speed": 14.0}, Vector3(0, 0, 4))], Vector3(0, 0, 8))
	var fastest := 0.0
	var slip := INF
	for i in 600:
		await w.step(0.3)
		var v := w.speed
		fastest = maxf(fastest, -v.z)
		if w.ball.z < 0:
			slip = absf(-v.z + w.node.angular_velocity.x * R)
			break
	var at := w.ball
	w.free_world()
	run.result("booster", absf(fastest - 14) < 0.5 and slip < 0.3 and absf(at.x) < 0.05 and absf(at.y - R) < 0.05, "ball left it at %.2f, slipping %.2f, at x %.2f y %.2f" % [fastest, slip, at.x, at.y])


# However it is touched, slowly or at full speed, the ball leaves it straight and down its middle.
func booster_aside() -> void:
	var worst := 0.0
	var slowest := INF
	for from: Array in [[-6.0, 0.0, 1.0], [-6.0, 0.9, 1.0], [6.0, 0.4, 1.0], [-6.0, 0.0, 0.4]]:
		var w := world([slab(Vector2(20, 30)), piece("launchers/booster", {}, Vector3(0, 0, 8))], Vector3(from[0], 0, 8 + from[1]))
		var on := false
		for i in 400:
			on = on or w.ball.z < 6.5
			await w.step(0.0 if on else from[2], -signf(from[0]), 0)
			if w.ball.z < -4:
				break
			if on:
				slowest = minf(slowest, w.speed.length()) if w.ball.z > 4 else slowest
		worst = maxf(worst, absf(w.ball.x))
		w.free_world()
	run.result("booster from the side", worst < 0.35 and slowest > 12, "at most %.2f off its line 12 units on, at least %.1f fast" % [worst, slowest])


# It shoots what is loose as well: pushed onto it, a cage flies over a gap to a deck below.
func booster_cage() -> void:
	var cage: Node3D = piece("interactables/cell", {}, Vector3(0, 0, 4))
	var w := world([slab(Vector2(8, 16)), piece("launchers/booster", {}, Vector3(0, 0, -5)), piece("platforms/slab", {"size": Vector2(12, 24)}, Vector3(0, -2, -25)), cage], Vector3(0, 0, 6))
	for i in 900:
		await w.step(1.0 if cage.global_position.z > -3.6 else 0.0)
	var at := cage.global_position
	w.free_world()
	run.result("booster shoots a cage", at.z < -13 and at.y < -0.4 and at.y > -2.1 and absf(at.x) < 1, "it came to rest at %s" % at.snappedf(0.1))


# Rolled at full speed into its far end, the ball never gets through.
func booster_backwards() -> void:
	var w := world([slab(Vector2(8, 24)), piece("launchers/booster", {}, Vector3(0, 0, 4))], Vector3(0, 0, -6))
	var furthest := -INF
	for i in 480:
		await w.step(1, 0, 1)
		furthest = maxf(furthest, w.ball.z)
	w.free_world()
	run.result("booster backwards", furthest < 4, "ball got to z %.2f of the 4 its middle is at" % furthest)


# Every body of every piece has a shape, or the editor marks it with a warning wherever it is used.
func shapes() -> void:
	var bare := PackedStringArray()
	for dir in DirAccess.get_directories_at("res://pieces"):
		for file in ResourceLoader.list_directory("res://pieces/" + dir):
			# Parts a piece makes for itself are not put in levels.
			if file.get_extension() != "tscn" or file in ["gate_cube.tscn", "gate_link.tscn", "bridge_plank.tscn"]:
				continue
			var p := piece(dir + "/" + file.get_basename())
			run.root.add_child(p)
			for body: Node in [p] + p.find_children("*", "CollisionObject3D", true, false):
				if body is CollisionObject3D and body.get_shape_owners().is_empty():
					bare.append(file)
			p.free()
	run.result("shapes", bare.is_empty(), "every body has one" if bare.is_empty() else "none on " + ", ".join(bare))
