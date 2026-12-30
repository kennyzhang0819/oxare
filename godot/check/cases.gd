extends RefCounted
# What check.gd runs. Each case is [name, coroutine]; it builds small levels, plays them, and reports.

const STEP := Sim.STEP
const R := Level.BALL_RADIUS

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner


# A sim under test. go() plays steps; the shorthands read the ball.
class World:
	var sim: Sim
	var tree: SceneTree
	var level: Dictionary

	func _init(on: SceneTree, l: Dictionary, from: Variant = null, dials: Tuning = Tuning.t) -> void:
		tree = on
		level = l
		sim = Sim.new(l, from, dials)

	func step(throttle := 0.0, fx := 0.0, fz := -1.0) -> void:
		sim.tick(throttle, fx, fz)
		await tree.physics_frame
		sim.settle()

	func go(steps: int, throttle := 0.0, fx := 0.0, fz := -1.0) -> void:
		for i in steps:
			await step(throttle, fx, fz)

	var ball: Vector3:
		get: return sim.ball.state.transform.origin
		set(v): sim.ball.state.transform = Transform3D(Basis.IDENTITY, v)

	var speed: Vector3:
		get: return sim.ball.state.linear_velocity
		set(v): sim.ball.state.linear_velocity = v

	# Distance along a ray to the first thing it meets, the ball aside, or INF.
	func ray(from: Vector3, dir: Vector3, length: float) -> float:
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * length)
		q.exclude = [sim.ball.rid]
		var hit := PhysicsServer3D.space_get_direct_state(sim.space).intersect_ray(q)
		return from.distance_to(hit.position) if hit else INF


# A level from its pieces with a start and goal set out of the way, so a case lists only what it is about.
func level(pieces: Array, start := Vector3.ZERO) -> Dictionary:
	var all: Array = [{"type": "start", "x": start.x, "y": start.y, "z": start.z}]
	all.append_array(pieces)
	all.append({"type": "goal", "x": 1000, "y": 0, "z": 0})
	var errors: Array[String] = []
	var out := Level.validate({"id": "check", "name": "check", "pieces": all}, errors)
	if out.is_empty():
		push_error("bad test level: %s" % [errors])
	return out


func world(pieces: Array, start := Vector3.ZERO, from: Variant = null, dials: Tuning = Tuning.t) -> World:
	return World.new(run, level(pieces, start), from, dials)


static func slab(x: float, z: float, w: float, d: float, more := {}) -> Dictionary:
	var out := {"type": "slab", "x": x, "y": 0, "z": z, "w": w, "d": d, "rot": 0, "tilt": 0}
	out.merge(more, true)
	return out


static func piece(type: String, x: float, z: float, more := {}) -> Dictionary:
	var out := {"type": type, "x": x, "y": 0, "z": z, "rot": 0}
	out.merge(more, true)
	return out


# How far a body has turned about its x axis, in degrees.
static func tilt_of(p: Sim.Part) -> float:
	var q := p.at.basis.get_rotation_quaternion()
	return rad_to_deg(wrapf(2 * atan2(q.x, q.w), -PI, PI))


func say(name: String, ok: bool, detail: String) -> void:
	run.result(name, ok, detail)


func all() -> Array[Array]:
	var out: Array[Array] = []
	for l in Levels.list:
		out.append(["level " + l.id, opens.bind(l)])
	out.append_array([
		["floor seam", floor_line.bind("seam", [slab(0, 0, 10, 10), slab(0, -15, 10, 20), slab(0, -30, 10, 10)])],
		["floor tee", floor_line.bind("tee", [slab(0, -5, 10, 20), slab(5, -25, 30, 20)])],
		["floor shaped", floor_line.bind("shaped", [slab(0, 0, 10, 10), slab(0, -15, 8, 20, {"shape": {"e": {"n": -1, "s": 1, "bow": -0.5}, "w": {"n": -1, "s": 1, "bow": -0.5}}}), slab(0, -30, 6, 10)])],
		["floor curve", floor_arc.bind("curve", 90, Vector2.ZERO, 15.0, 1.45)],
		["floor c-curve", floor_arc.bind("c-curve", 180, Vector2(2, -2), 13.0, 3.0)],
		["floor q-curve", floor_arc.bind("q-curve", 270, Vector2(2, -2), 13.0, 4.5)],
		["fences", fences], ["curve maps", curve_maps], ["stools", stools], ["bean push", bean_push], ["bean track", bean_track],
		["jumps", jumps], ["jump turned", jump_turned], ["jump moving", jump_moving], ["tilted props", tilted_props], ["stops", stops],
		["gates", gates], ["kick gap", kick_gap], ["rolled props", rolled_props], ["fence hold", fence_hold], ["bumper", bumper],
		["magnet", magnet], ["slide kicker", slide_kicker], ["ramps", ramps], ["holes", holes], ["side", side], ["push", push],
		["walls", walls], ["curve roll", curve_roll], ["curve roll fit", curve_roll_fit], ["wall hole", wall_hole], ["twist rolled", twist_rolled],
		["bridge", bridge], ["rails", rails], ["rails ends", rails_ends], ["rails closed", rails_closed], ["treadmill", treadmill],
		["plank", plank], ["plank side", plank_side], ["plank side in", plank_side_in], ["plank side tilt", plank_side_tilt], ["plank stool", plank_stool],
		["plank mounts", plank_mounts], ["plank mid", plank_mid], ["support", support], ["kickers", kickers], ["hoops", hoops],
		["seesaw", seesaw], ["seesaw under", seesaw_under], ["seesaw dips", seesaw_dips], ["board", board], ["freeze", freeze], ["plank raised", plank_raised],
		["plank flat", plank_flat], ["plank lean", plank_lean], ["tube climbs", tube_climbs], ["tube manual", tube_manual], ["tube side", tube_side],
		["smooth paths", smooth_paths], ["tube curve", tube_curve], ["mover schedule", mover_schedule], ["mover rides", mover_rides], ["mover carry", mover_carry],
		["twist", twist], ["curl", curl],
	] as Array[Array])
	for k in 3:
		out.append(["tube phasing %d" % (k + 1), tube_phasing.bind(k)])
	for name: String in ["slab", "holed", "curve end", "curve arc", "ramp low", "ramp high"]:
		out.append(["phasing " + name, phasing.bind(name)])
	return out


# --- Levels ---

# Every level: the ball rests in the start pad's bowl, rolls off it under throttle, and keeps to the speed cap.
func opens(l: Dictionary) -> void:
	var w := World.new(run, l)
	var start := Level.start_of(l)
	await w.go(240)
	var rest := w.ball
	var peak := 0.0
	for i in 240:
		await w.step(1)
		peak = maxf(peak, Vector2(w.speed.x, w.speed.z).length())
	var after := w.ball
	w.sim.free_world()
	var ok := absf(rest.y - (start.y + Level.START_PAD_REST)) < 0.02 and after.z < rest.z - 1 and peak <= Tuning.t.max_speed + 0.01
	say("level %s" % l.id, ok, "%d pieces, rests %.3f above its pad, rolled %.2f, peak %.2f" % [l.pieces.size(), rest.y - start.y, rest.z - after.z, peak])


# --- The floor ---

# The floor's shape is checked under fixed dials, so the result is about the floor and not the feel.
static func floor_dials() -> Tuning:
	var t := Tuning.new()
	t.gravity = 5
	t.throttle_force = 9
	t.max_speed = 6.5
	return t


# The ball dips faintly into the groove at each seam it crosses, but never hops or sinks more than a few hundredths.
func floor_line(name: String, pieces: Array) -> void:
	var w := world(pieces, Vector3.ZERO, null, floor_dials())
	await w.go(120)
	var off := 0.0
	var dip := 0.0
	for i in 600:
		if w.ball.z < -33:
			break
		await w.step(1)
		if Vector2(w.ball.x, w.ball.z).length() >= Level.START_PAD_R + 5:
			off = maxf(off, absf(w.ball.y - R))
			dip = maxf(dip, R - w.ball.y)
	w.sim.free_world()
	say(name, off < 0.05 and dip > 0.01, "floor deviation %.4f, groove dip %.3f" % [off, dip])


# Round a curve, steered about `c` at `radius` until it has turned `until`, the floor stays flat.
func floor_arc(name: String, sweep: float, c: Vector2, radius: float, until: float) -> void:
	var w := world([piece("curve", 0, 0, {"inner": 10, "outer": 20, "sweep": sweep})], Vector3(15, 0, -1.2), null, floor_dials())
	await w.go(120)
	var off := 0.0
	var turned := 0.0
	var last := NAN
	for i in 120 * 14:
		var d := Vector2(w.ball.x, w.ball.z) - c
		var a := atan2(-d.y, d.x)
		if not is_nan(last):
			turned += wrapf(a - last, -PI, PI)
		last = a
		if turned > until:
			break
		var k := (radius - d.length()) * 0.2
		await w.step(1, -sin(a) + cos(a) * k, -cos(a) - sin(a) * k)
		if Vector2(w.ball.x - 15, w.ball.z + 1.2).length() >= Level.START_PAD_R + 5:
			off = maxf(off, absf(w.ball.y - R))
	w.sim.free_world()
	say(name, off < 0.02 and turned > until, "floor deviation %.4f over %.2f radians" % [off, turned])


# A fence is exactly its drawn rail: its top and side are where they are drawn, nothing is above it, and where a span
# stops there is none.
func fences() -> void:
	var probe := func(key: String, spans: Array, s: float) -> Dictionary:
		var p := piece("curve", 0, 0, {"inner": 10, "outer": 20, "fences": {key: spans}})
		for side in Level.fence_sides(Level.validate({"id": "x", "name": "x", "pieces": [p, piece("start", 99, 0), piece("goal", 99, 9)]}).pieces[0]):
			if side.key == key:
				var a := side.at(s, Level.FENCE_RAIL_INSET)
				return {"piece": p, "at": a, "out": (a - side.at(s, Level.FENCE_RAIL_INSET + 0.1)).normalized()}
		return {}
	var n := slab(0, -5, 10, 10, {"fences": {"n": [[0, 5]]}})
	var ramp := piece("ramp", 0, -12, {"w": 8, "d": 24, "rise": 4, "fences": {"e": [[0, 12]]}})
	var inset := Level.FENCE_RAIL_INSET
	for c: Array in [
		["slab-n", {"piece": n, "at": Vector3(-2.5, 0, -10 + inset), "out": Vector3(0, 0, -1)}, true],
		["slab-n-gap", {"piece": n, "at": Vector3(2.5, 0, -10 + inset), "out": Vector3(0, 0, -1)}, false],
		["outer", probe.call("outer", [[0, 45]], 22.5), true],
		["outer-gap", probe.call("outer", [[0, 45]], 70.0), false],
		["inner", probe.call("inner", [[0, 45]], 22.5), true],
		["ramp-e", {"piece": ramp, "at": Vector3(4 - inset, 4, -18), "out": Vector3(1, 0, 0)}, true],
		["ramp-e-gap", {"piece": ramp, "at": Vector3(4 - inset, 0, -6), "out": Vector3(1, 0, 0)}, false],
	]:
		var w := world([c[1].piece, slab(-40, 40, 4, 4)], Vector3(-40, 0, 40))
		await w.step()
		var at: Vector3 = c[1].at
		var out: Vector3 = c[1].out
		# On a curve a fenced probe sits on the nearest corner of the rail's own line, where it is centred.
		if c[2] and c[1].piece.type == "curve":
			var best := INF
			var from := at
			for p: Dictionary in w.level.pieces:
				if p.type == "fence":
					for q in Level.rings_to_world(p, Level.fence_rings(p)):
						if absf(q.c.y - Level.FENCE_RAIL_Y) < 0.01 and Vector2(q.c.x - from.x, q.c.z - from.z).length() < best:
							best = Vector2(q.c.x - from.x, q.c.z - from.z).length()
							at = Vector3(q.c.x, 0, q.c.z)
		var top := at.y + Level.FENCE_RAIL_Y + Level.RAIL_R
		var hit := at.y + 3 - w.ray(at + Vector3(0, 3, 0), Vector3.DOWN, 6)
		var across := w.ray(at - out + Vector3(0, Level.FENCE_RAIL_Y, 0), out, 2)
		var above := w.ray(Vector3(at.x, top + 0.02, at.z) - out, out, 2)
		w.sim.free_world()
		var ok: bool = absf(hit - top) < 0.01 and absf(across - (1 - Level.RAIL_R)) < 0.01 and above == INF if c[2] else hit < at.y + 0.01 and across == INF
		say("fence-" + c[0], ok, "first hit at %.3f, rail top %.3f, side at %.3f" % [hit, top, across])


# A curve's strip maps back to itself at every sweep, and its ends run dead straight.
func curve_maps() -> void:
	var worst := 0.0
	for sweep in Level.CURVE_SWEEPS:
		var c := Level.Strip.new({"inner": 10.0, "outer": 20.0, "sweep": sweep})
		for i in 61:
			for r: float in [9.7, 10.0, 15.0, 20.0, 20.3]:
				var u := c.length * i / 60
				var q := c.at(u, r)
				worst = maxf(worst, absf(c.param(q.x, q.y) - u))
	say("curve-param", worst < 1e-4, "strips map back to within %.6f" % worst)
	var fp := Level.platform_footprint({"type": "curve", "x": 0.0, "y": 0.0, "z": 0.0, "inner": 10.0, "outer": 20.0, "rot": 0.0})
	var last := fp[-1]
	var ok := fp[0][2].distance_to(Vector2(20, -2)) < 1e-5 and last[0].distance_to(Vector2(2, -10)) < 1e-5 and last[2].distance_to(Vector2(0, -20)) < 1e-5
	say("curve-straight", ok, "both ends run %s straight before the arc" % Level.CURVE_STRAIGHT)


# --- Props that slide, sweep or launch ---

# A stool slides along its track and stops at its end; pushed from the side it stops the ball like a wall.
func stools() -> void:
	for c: Array in [
		["along", 0, "x", Vector2(-6, -6), Vector2(1, 0), Vector2(3, -6), true],
		["across", 0, "x", Vector2(0, -2), Vector2(0, -1), Vector2(0, -6), false],
		["rotated", 90, "x", Vector2(0, -2), Vector2(0, -1), Vector2(0, -9), true],
		["front-back", 0, "z", Vector2(0, -2), Vector2(0, -1), Vector2(0, -9.5), true],
		["front-back-across", 0, "z", Vector2(-6, -6), Vector2(1, 0), Vector2(0, -6), false],
		["skewed", 30, "x", Vector2(-3.5, -4), Vector2(cos(PI / 6), -sin(PI / 6)), Vector2(3 * cos(PI / 6), -6 - 3 * sin(PI / 6)), true],
	]:
		var w := world([slab(0, -8, 16, 16), piece("stool", 0, -6, {"rot": c[1], "slide": c[2]})], Vector3(-6, 0, -14), Vector3(c[3].x, 0, c[3].y))
		var s := w.sim.planks[0]
		var home := s.at
		var along := Vector3(c[4].x, 0, c[4].y)
		var drift := 0.0
		for i in 480:
			await w.step(1, c[4].x, c[4].y)
			var d := s.at.origin - home.origin
			drift = maxf(drift, maxf((d - along * d.dot(along)).length() if c[6] else d.length(), s.at.basis.y.distance_to(Vector3.UP)))
		var end := Vector2(s.at.origin.x, s.at.origin.z)
		var stopped: bool = c[6] or (w.ball - home.origin).dot(along) < 0
		w.sim.free_world()
		say("stool-" + c[0], end.distance_to(c[5]) < 0.05 and drift < 0.01 and stopped, "at x %.3f z %.3f, off its track %.4f" % [end.x, end.y, drift])


# A bean keeps exactly to its schedule and shoves a resting ball out of its way.
func bean_push() -> void:
	var w := world([slab(0, -8, 16, 16), piece("bean", -7, -6, {"speed": 4, "path": [{"x": 14, "y": 0, "z": 0}]})], Vector3(-6, 0, -14), Vector3(0, 0, -6))
	var b: Sim.BeanPart = w.sim.planks[0]
	var off := 0.0
	var lean := 0.0
	for i in 480:
		await w.step()
		off = maxf(off, b.at.origin.distance_to(b.track.at(w.sim.time).origin))
		lean = maxf(lean, absf(b.at.basis.y.y))
	var ball := w.ball
	w.sim.free_world()
	say("bean-push", (ball.x > 3 or ball.y < -1) and off < 1e-3 and lean < 1e-3, "ball shoved to x %.2f y %.2f, bean off its schedule %.5f" % [ball.x, ball.y, off])


# A loop closes and comes round each period; a ping-pong runs at its speed and rests at its far node.
func bean_track() -> void:
	var p := {"type": "bean", "x": 4.0, "y": 0.0, "z": 0.0, "rot": 0.0, "r": 0.5, "len": 2.4, "speed": 3.0, "wait": 0.0, "offset": 0.0, "loop": "loop", "smooth": true, "path": [
		{"x": -4.0, "y": 0.0, "z": -4.0, "bend": 0.0}, {"x": -8.0, "y": 0.0, "z": 0.0, "bend": 0.0}, {"x": -4.0, "y": 0.0, "z": 4.0, "bend": 0.0}]}
	var t := Level.BeanTrack.new(p)
	var period := t.length / 3
	var a := t.at(0).origin
	var c := t.at(period / 3).origin
	var round_ok := absf(Vector2(c.x, c.z).length() - 4) < 0.3 and c.distance_to(a) > 4
	var pp := p.duplicate()
	pp.loop = "pingpong"
	pp.erase("smooth")
	pp.path = [{"x": -12.0, "y": 0.0, "z": 0.0, "bend": 0.0}]
	var q := Level.BeanTrack.new(pp)
	var far := (q.length + 3) / 3
	var ok := t.pts[0].distance_to(t.pts[-1]) < 1e-5 and t.at(period).origin.distance_to(a) < 1e-3 and round_ok
	ok = ok and absf((q.dist(2.05) - q.dist(1.95)) / 0.1 - 3) < 1e-5 and absf(q.dist(far) - 12) < 1e-5 and q.dist(far + 0.2) < 12
	say("bean-track", ok, "a loop of %.2f comes round each %.2f s; a ping-pong rests at %.3f" % [t.length, period, q.dist(far)])


# A jump pad's launch square throws the ball its rise up, keeping its speed over the ground; beside it nothing happens.
func jumps() -> void:
	for c: Array in [["rest", Vector3(0, Level.JUMP_H, -10), 0], ["rolling", Vector3(0, 0, -2), 1], ["beside", Vector3(1, 0, -2), 1]]:
		var w := world([slab(0, -12, 12, 30), piece("jump", 0, -10, {"rise": 4})], Vector3(-4, 0, 0), c[1])
		var peak := -INF
		var kick := 0.0
		var before := Vector2.ZERO
		var after := Vector2.ZERO
		for i in 720:
			var v0 := w.speed
			await w.step(c[2])
			if w.speed.y - v0.y > kick:
				kick = w.speed.y - v0.y
				before = Vector2(v0.x, v0.z)
				after = Vector2(w.speed.x, w.speed.z)
			peak = maxf(peak, w.ball.y - R - Level.JUMP_H)
			if peak > 2 and w.speed.y < 0:
				break
		w.sim.free_world()
		var ok := absf(peak - 4) < 0.1 and (before.length() < 0.1 or (absf(after.length() / before.length() - 1) < 0.03 and absf(before.angle_to(after)) < 0.01))
		if c[0] == "beside":
			ok = peak < 0.5
		say("jump-" + c[0], ok, "peaked %.3f above the pad, ground speed %.2f -> %.2f" % [peak, before.length(), after.length()])


# A rolled or tilted pad launches along its own up, off to the side it leans toward.
func jump_turned() -> void:
	var w := world([slab(0, -12, 12, 30), piece("jump", 0, -10, {"rise": 4, "roll": 20})], Vector3(-4, 0, 0), Vector3(0, 0, -2))
	var peak := 0.0
	var side_speed := 0.0
	for i in 480:
		await w.step(1)
		peak = maxf(peak, w.ball.y)
		if w.ball.y > 1.5:
			side_speed = minf(side_speed, w.speed.x)
	w.sim.free_world()
	say("jump-rolled", peak > 3 and side_speed < -0.5, "launched to y %.2f, thrown sideways at %.2f" % [peak, side_speed])
	w = world([slab(0, -12, 12, 40), piece("jump", 0, -10, {"rise": 4, "tilt": 20})], Vector3(-4, 0, 0))
	w.ball = Level.frame_of(w.level.pieces[2]) * Vector3(0, Level.JUMP_H + R + 0.05, 0)
	w.speed = Vector3.ZERO
	peak = 0
	var back := 0.0
	for i in 360:
		await w.step()
		peak = maxf(peak, w.ball.y)
		back = maxf(back, w.speed.z)
	w.sim.free_world()
	say("jump-tilted", peak > 3 and back > 1, "launched to y %.2f, thrown toward +z at %.2f" % [peak, back])


# A pad riding a moving platform launches wherever the platform has carried it.
func jump_moving() -> void:
	var w := world([slab(-20, 4, 8, 16), slab(0, 0, 6, 6, {"move": {"speed": 3, "stops": [{"x": 14, "y": 0, "z": 0}]}}), piece("jump", 0, 0, {"rise": 4})], Vector3(-20, 0, 0))
	var route := w.sim.movers[0].route
	await w.go(361)
	var at := route.at(w.sim.time)
	w.ball = at + Vector3(0, Level.JUMP_H + R + 0.05, 0)
	w.speed = (at - route.at(w.sim.time - STEP)) / STEP
	var peak := 0.0
	for i in 360:
		await w.step()
		peak = maxf(peak, w.ball.y - R - Level.JUMP_H)
	w.sim.free_world()
	say("jump-moving", at.x > 3 and peak > 3.5, "platform carried to x %.2f, peaked %.2f above the pad" % [at.x, peak])


# Tilted props rest on the floor as drawn, neither dropping nor popping when the physics starts.
func tilted_props() -> void:
	for c: Array in [[piece("crate", 0, -6, {"w": 1, "h": 2, "d": 1.4, "tilt": 90}), 0.7], [piece("barrel", 0, -6, {"r": 0.4, "h": 1.4, "tilt": 90}), 0.4]]:
		var w := world([slab(0, -4, 10, 20), c[0]], Vector3(0, 0, 4))
		var lo := INF
		var hi := -INF
		for i in 240:
			await w.step()
			lo = minf(lo, w.sim.crates[0].at.origin.y)
			hi = maxf(hi, w.sim.crates[0].at.origin.y)
		w.sim.free_world()
		say("tilted-" + c[0].type, lo > c[1] - 0.03 and hi < c[1] + 0.05, "rode between y %.3f and %.3f, want %s" % [lo, hi, c[1]])


# A blockade, a pillar and a column stop the ball, and don't pop it up.
func stops() -> void:
	for type: String in ["blockade", "pillar", "column"]:
		var w := world([slab(0, -5, 10, 30), piece(type, 0, -8)])
		await w.go(120)
		var far := 0.0
		var high := 0.0
		for i in 480:
			await w.step(1)
			far = minf(far, w.ball.z)
			high = maxf(high, w.ball.y)
		w.sim.free_world()
		say("stop-" + type, far > -8 and high < 1.2, "ball got to z %.2f, y %.2f" % [far, high])


# A gate's cube hangs still until the ball knocks it swinging, and the ball never gets inside it; past it is untouched.
func gates() -> void:
	for c: Array in [["gate-hit", 0.0, true], ["gate-past", 2.5, false]]:
		var w := world([slab(0, -12, 8, 32), piece("gate", 0, -10)], Vector3.ZERO, Vector3(c[1], 0, -2))
		var parts: Array = w.sim.bridges[2]
		var cube: Sim.Part = parts[-1]
		var rest := cube.at.origin
		await w.go(120)
		var still := cube.at.origin.distance_to(rest)
		var swing := 0.0
		var far := 0.0
		var near := INF
		var gap := 0.0
		for i in 480:
			await w.step(1)
			var at := cube.at.origin
			swing = maxf(swing, Vector2(at.x - rest.x, at.z - rest.z).length())
			far = minf(far, w.ball.z)
			near = minf(near, w.ball.distance_to(at))
			gap = maxf(gap, chain_gap(w.level.pieces[2], parts))
		w.sim.free_world()
		var ok := still < 0.01 and near > Level.GATE_CUBE / 2 + R - 0.05 and gap < 0.05 and (swing > 0.3 if c[2] else swing < 0.01 and far < -14)
		say(c[0], ok, "drifted %.3f at rest, swung %.2f, ball came %.2f from its centre, chain came apart by %.3f" % [still, swing, near, gap])


# How far apart a gate's chain has come at its worst joint.
func chain_gap(p: Dictionary, parts: Array) -> float:
	var hang := Level.gate_hang(p)
	var links := Level.gate_links(p)
	var worst := 0.0
	for k in links.size():
		var last := k == links.size() - 1
		var y: float = -hang.chain if last else (links[k] + links[k + 1]) / 2
		var next: float = hang.cube - hang.pivot if last else links[k + 1]
		worst = maxf(worst, (parts[k].at * Vector3(0, y - links[k], 0)).distance_to(parts[k + 1].at * Vector3(0, y - next, 0)))
	return worst


# From full speed with forward held, a 1-high kicker on a platform's end carries the ball over an 8 gap.
func kick_gap() -> void:
	var w := world([slab(0, -20, 12, 40), piece("kicker", 0, -38.5), slab(0, -64, 12, 32)])
	var land := NAN
	var across := false
	for i in 120 * 14:
		await w.step(1)
		if w.ball.y < -1:
			break
		if is_nan(land) and w.ball.z < -40.5 and w.speed.y <= 0 and w.ball.y < 0.6:
			land = -40 - w.ball.z
		across = w.ball.z < -52 and w.ball.y > 0.4
		if across:
			break
	w.sim.free_world()
	say("kick-gap", across, "came down %.2f past the edge" % land)


# A magnet on a wall pulls the ball up toward its own axis; a bumper on one still throws it back.
func rolled_props() -> void:
	var base := [slab(0, 0, 16, 16), piece("block", 3, 0, {"w": 1, "h": 6, "d": 16})]
	var w := world(base + [piece("magnet", 2.5, 0, {"y": 2.5, "roll": 90})], Vector3(1.2, 0, 0))
	var top := 0.0
	for i in 360:
		await w.step()
		top = maxf(top, w.ball.y)
	w.sim.free_world()
	say("rolled-magnet", top > 1.5, "lifted the ball to y %.2f" % top)
	w = world(base + [piece("bumper", 2.5, -3, {"y": 1, "roll": 90})], Vector3(1.6, 0, 4))
	var back := 0.0
	for i in 360:
		await w.step(0 if back > 0 else 1)
		back = maxf(back, w.speed.z)
	w.sim.free_world()
	say("rolled-bumper", back > Tuning.t.bumper_kick - 1, "threw the ball back at %.2f" % back)


# A fence holds a full-speed ball, head-on and at 30 degrees.
func fence_hold() -> void:
	for deg: float in [0.0, 30.0]:
		var a := deg_to_rad(deg)
		var w := world([slab(0, -40, 40, 140), piece("fence", 4, 25, {"path": [{"x": 0, "y": 0, "z": -130, "bend": 0.2}]})], Vector3(-12, 0, 0))
		var far := -INF
		for i in 960:
			await w.step(1, cos(a), -sin(a))
			far = maxf(far, w.ball.x)
		w.sim.free_world()
		say("fence-hold %d" % deg, far < 4.5, "ball got to x %.2f, the rail is at 4" % far)


func bumper() -> void:
	var w := world([slab(0, -5, 10, 30), piece("bumper", 0, -8)])
	var far := 0.0
	var back := 0.0
	var high := 0.0
	for i in 360:
		await w.step(0 if back > 0 else 1)
		far = minf(far, w.ball.z)
		high = maxf(high, w.ball.y)
		back = maxf(back, w.speed.z)
	w.sim.free_world()
	say("bumper", far > -7 and back > Tuning.t.bumper_kick - 0.5 and high < 1.2, "thrown back at %.2f from z %.2f" % [back, far])


# A magnet draws in a ball inside its reach, leaves one outside alone, and full throttle always escapes it.
func magnet() -> void:
	var pieces := [slab(0, -10, 10, 30), piece("magnet", 0, -10)]
	var strong := Tuning.new()
	var near := world(pieces, Vector3.ZERO, Vector3(0, 0, -14), strong)
	var far := world(pieces, Vector3.ZERO, Vector3(0, 0, -16))
	var gap := func(w: World) -> float: return Vector2(w.ball.x, w.ball.z + 10).length()
	await far.go(360)
	await near.go(360)
	var held: float = gap.call(near)
	var still: float = gap.call(far)
	strong.magnet_force = Tuning.RANGES.magnet_force[1]
	strong.magnet_hold = Tuning.RANGES.magnet_hold[1]
	var steps := 0
	while steps < 960 and gap.call(near) < Level.MAGNET_REACH:
		await near.step(1)
		steps += 1
	near.sim.free_world()
	far.sim.free_world()
	say("magnet", held < Level.MAGNET_R + R + 0.1 and absf(still - 6) < 0.05 and steps < 960, "held at %.2f, outside rests at %.2f, escaped at full strength in %.2f s" % [held, still, steps * STEP])


# A sliding kicker launches a ball rolled up it, and gives way sideways to one hitting its side.
func slide_kicker() -> void:
	for from_side: bool in [false, true]:
		var w := world([slab(0, -8, 20, 24), piece("kicker", 0, -8, {"track": 8, "offset": 0})], Vector3(-6, 0, -8) if from_side else Vector3.ZERO)
		var k := w.sim.planks[0]
		var home := k.at.origin
		var peak := 0.0
		for i in 360:
			await w.step(1, 1 if from_side else 0, 0 if from_side else -1)
			peak = maxf(peak, w.ball.y)
		var d := k.at.origin - home
		w.sim.free_world()
		say("slide-kicker" + ("-side" if from_side else ""), Vector2(d.y, d.z).length() < 0.01 and (d.x > 0.5 if from_side else peak > 1.2), "moved %.2f along its track, %.3f off it, ball peaked at %.2f" % [d.x, Vector2(d.y, d.z).length(), peak])


# --- Platforms ---

# A ramp carries the ball a whole rise up or down and leaves it resting on the far slab.
func ramps() -> void:
	for rise: float in [4.0, -4.0]:
		var y0 := 0.0 if rise > 0 else 1.0
		var y1 := y0 + rise
		var w := world([slab(0, -5, 10, 10, {"y": y0}), piece("ramp", 0, -20, {"y": y0, "w": 10, "d": 20, "rise": rise, "fences": {"e": true, "w": true}}), slab(0, -40, 10, 20, {"y": y1})], Vector3(0, y0, -3))
		await w.go(120)
		for i in 120 * 12:
			if w.ball.z <= -42:
				break
			await w.step(1)
		await w.go(120)
		var at := w.ball
		w.sim.free_world()
		say("ramp %+d" % rise, at.z <= -42 and absf(at.y - (y1 + R)) < 0.1, "ball ended at z %.2f y %.2f, want y %.2f" % [at.z, at.y, y1 + R])


# A hole swallows the ball and the floor beside it still carries one; across an edge it notches the slab.
func holes() -> void:
	for c: Array in [["through", 0, 0, true, false], ["beside", 4, 0, false, false], ["notch", 4, 5, true, false], ["past-notch", -1, 5, false, false], ["glass", 0, 0, true, true], ["glass-beside", 4, 0, false, true]]:
		var w := world([slab(0, -5, 10, 30, {"glass": c[4]}), piece("hole", c[2], -9, {"w": 4, "d": 6})], Vector3(c[1], 0, 0))
		await w.go(120)
		var low := INF
		for i in 480:
			await w.step(1)
			low = minf(low, w.ball.y)
		w.sim.free_world()
		say("hole-" + c[0], (low < -2) == c[3], "lowest y %.2f" % low)


# A slab 1.5 up stops the ball with its side wall; the ball just fits under one 2 up.
func side() -> void:
	for c: Array in [[1.5, false], [2.0, true]]:
		var w := world([slab(0, -15, 10, 30), slab(0, -20, 10, 20, {"y": c[0]})], Vector3(0, 0, -2))
		await w.go(120)
		var far := 0.0
		for i in 480:
			await w.step(1)
			far = minf(far, w.ball.z)
		w.sim.free_world()
		say("side %s" % c[0], (far < -10.5) == c[1], "ball got to z %.2f" % far)


# Crates, barrels and cubes get shoved along and stay on the floor; a barrier stops the ball.
func push() -> void:
	var w := world([slab(0, -5, 10, 30), piece("crate", 0, -6, {"w": 1.2, "h": 1.2, "d": 1.2}), piece("barrier", 0, -16)])
	await w.go(120)
	var far := 0.0
	for i in 600:
		await w.step(1)
		if absf(w.ball.x) < Level.BARRIER_W / 2:
			far = minf(far, w.ball.z)
	var c := w.sim.crates[0].at.origin
	w.sim.free_world()
	say("push-crate", c.z < -8 and c.z > -15.6 and c.y > 0.3 and far > -16, "crate shoved to z %.2f, barrier holds the ball at %.2f" % [c.z, far])
	for type: String in ["barrel", "cube"]:
		w = world([slab(0, -5, 10, 30), piece(type, 0, -6)])
		await w.go(120)
		await w.go(360, 1)
		c = w.sim.crates[0].at.origin
		w.sim.free_world()
		say("push-" + type, c.z < -8 and c.y > 0.3, "shoved to z %.2f y %.2f" % [c.z, c.y])


# A slab stood up on edge is a wall: the ball never passes it, though wall grip lets it climb to the rounded top.
func walls() -> void:
	for c: Array in [["tilted", slab(0, -12, 10, 2, {"y": 1, "tilt": 90})], ["rolled", slab(0, -12, 2, 10, {"y": 1, "rot": 90, "roll": 90})]]:
		var w := world([slab(0, -5, 10, 30), c[1]])
		await w.go(120)
		var far := 0.0
		for i in 480:
			await w.step(1)
			far = minf(far, w.ball.z)
		w.sim.free_world()
		say("wall-" + c[0], far > -12, "ball got to z %.2f, the wall's face is at -12" % far)


# A curve rolled over is solid as drawn: a ball dropped on the face that now points up rests on it.
func curve_roll() -> void:
	for roll: float in [180.0, 150.0]:
		var w := world([slab(-30, -5, 8, 16), piece("curve", 0, -20, {"y": 2, "inner": 8, "outer": 16, "roll": roll})], Vector3(-30, 0, 0))
		var p: Dictionary = w.level.pieces[2]
		var c := Level.Strip.new(p)
		var q := c.at(c.length / 2, 12)
		var face := Level.origin_of(p) + Level.CurveRoll.new(p).at(Vector3(q.x, -Level.PLATFORM_THICKNESS, q.y))
		w.ball = face + Vector3(0, 1.5, 0)
		w.speed = Vector3.ZERO
		var n := Vector3(sin(deg_to_rad(roll)), -cos(deg_to_rad(roll)), 0)
		var near := INF
		for i in 150:
			await w.step()
			near = minf(near, (w.ball - face).dot(n))
		w.sim.free_world()
		say("curve-roll %d" % roll, absf(near - R) < 0.05, "ball's centre came %.3f from the rolled face" % near)


# A slab twisted 30 meets a C rolled 30 about the end it touches exactly, and the C's swinging end lands on the grid.
func curve_roll_fit() -> void:
	var s := {"type": "slab", "x": 0.0, "y": 0.0, "z": -52.0, "w": 8.0, "d": 16.0, "rot": 0.0, "tilt": 0.0, "twist": 30.0}
	var p := {"type": "curve", "x": 8.0, "y": 0.0, "z": -60.0, "inner": 8.0, "outer": 16.0, "rot": 0.0, "sweep": 180.0, "roll": 30.0, "rollAt": "b"}
	var c := Level.Strip.new(p)
	var roll := Level.CurveRoll.new(p)
	var gap := 0.0
	var miss := 0.0
	for k: float in [0.0, 0.5, 1.0]:
		var b := c.at(c.length, 16 - 8 * k)
		gap = maxf(gap, (Level.origin_of(s) + Level.twist_point(s, Vector3(-4 + 8 * k, 0, -8))).distance_to(Level.origin_of(p) + roll.at(Vector3(b.x, 0, b.y))))
		var a := c.at(0, 8 + 8 * k)
		var x := -4 + 8 * k
		miss = maxf(miss, (Level.origin_of(p) + roll.at(Vector3(a.x, 0, a.y))).distance_to(Vector3(17 + x * cos(PI / 6), 10 + x * sin(PI / 6), -60)))
	say("curve-roll-fit", gap < 1e-4 and miss < 1e-4, "misses the twisted slab by %.6f and the rolled one by %.6f" % [gap, miss])


# A hole turned with a wall lets the ball through it; without one the wall stops it.
func wall_hole() -> void:
	for holed: bool in [false, true]:
		var wall := slab(0, -12, 4, 10, {"y": 2, "rot": 90, "roll": 90})
		var at := Level.frame_of(wall) * Vector3(-1.15, 0, 0)
		var pieces := [slab(0, -9, 10, 34), wall]
		if holed:
			pieces.append({"type": "hole", "x": at.x, "y": at.y, "z": at.z, "w": 1.5, "d": 2, "rot": 90, "roll": 90})
		var w := world(pieces)
		await w.go(120)
		var far := 0.0
		for i in 600:
			await w.step(1)
			far = minf(far, w.ball.z)
		w.sim.free_world()
		say("wall-hole " + ("open" if holed else "shut"), far < -14 if holed else far > -12, "ball got to z %.2f" % far)


# A slab rolled and twisted holds the ball on whichever of its drawn faces points up, all along it.
func twist_rolled() -> void:
	var s := slab(6, -6, 8, 32, {"y": 22, "rot": 90, "roll": 90, "twist": 90})
	var worst := INF
	for lz: float in [-14.0, -8.0, 0.0, 8.0]:
		var w := world([slab(40, -2, 8, 8), s], Vector3(40, 0, 0))
		var p: Dictionary = w.level.pieces[2]
		var face := func(y: float) -> Vector3: return Level.frame_of(p) * Level.twist_point(p, Vector3(0, y, lz))
		var a: Vector3 = face.call(0.0)
		var n: Vector3 = face.call(1.0) - a
		if n.y < 0:
			n = -n
			a = face.call(-Level.PLATFORM_THICKNESS)
		w.ball = a + n * 1.5
		w.speed = Vector3.ZERO
		for i in 180:
			await w.step()
			worst = minf(worst, (w.ball - a).dot(n))
		w.sim.free_world()
	say("twist-rolled", worst > R - 0.05, "ball's centre came no nearer its face than %.3f" % worst)


# Onto a twisted slab from the flat one before it the ball crosses without a hop and stays on the turning top.
func twist() -> void:
	var w := world([slab(0, -4, 8, 8), slab(0, -16, 8, 16, {"twist": 30})], Vector3(0, 0, -2))
	var p: Dictionary = w.level.pieces[2]
	var worst := 0.0
	var steps := 0
	for i in 720:
		await w.step(1)
		var b := w.ball
		if b.z > -8.5 or b.z < -22 or absf(b.x) > 3:
			continue
		worst = maxf(worst, absf(b.y - Level.platform_height_at(p, b.x, b.z) - R / cos(Level.twist_at(p, b.z - p.z))))
		steps += 1
	w.sim.free_world()
	say("twist", worst < 0.06 and steps >= 30, "ball kept within %.3f of the rolled top over %d steps" % [worst, steps])


# Onto a curled slab the same way, then up the quarter pipe a radius inside its circle until gravity turns it back.
func curl() -> void:
	var w := world([slab(0, -4, 8, 8), slab(0, -16, 8, 16, {"curl": 90})], Vector3(0, 0, -2))
	var p: Dictionary = w.level.pieces[2]
	var big := Level.curl_radius(p)
	var near: float = p.z + p.d / 2
	var worst := 0.0
	var flat := 0.0
	var top := 0.0
	var steps := 0
	var last := w.ball
	for i in 480:
		await w.step(1)
		var b := w.ball
		if b.z > last.z + 1e-4:
			break
		last = b
		top = maxf(top, b.y)
		if b.z > near:
			if b.z < near + 3:
				flat = maxf(flat, absf(b.y - R))
		elif b.z >= near - big + 1 and absf(b.x) <= 3:
			worst = maxf(worst, absf(Vector2(b.y - big, b.z - near).length() - (big - R)))
			steps += 1
	w.sim.free_world()
	say("curl", worst < 0.06 and flat < 0.06 and steps >= 30 and top > 2, "ball rode up to y %.2f within %.3f of the curve, %.3f on the flat" % [top, worst, flat])


# --- Bridges, rails, treadmills ---

# A bridge sags a little at rest, the ball rolls across it, and the chain never comes apart.
func bridge() -> void:
	var w := world([slab(0, -5, 10, 10), piece("bridge", 0, -15, {"w": 4, "d": 10}), slab(0, -25, 10, 10)], Vector3(0, 0, -2))
	var parts: Array = w.sim.bridges[2]
	var half: float = Level.bridge_chain(w.level.pieces[2]).seg / 2
	var sag := func() -> float:
		var low := INF
		for q: Sim.Part in parts:
			low = minf(low, q.at.origin.y)
		return low + Level.BRIDGE_HINGE_DROP
	await w.go(240)
	var rest: float = sag.call()
	var low := INF
	var gap := 0.0
	for i in 1200:
		if w.ball.z <= -24:
			break
		await w.step(1)
		if w.ball.z < -10 and w.ball.z > -20:
			low = minf(low, w.ball.y)
		for k in range(1, parts.size()):
			gap = maxf(gap, (parts[k - 1].at * Vector3(0, 0, -half)).distance_to(parts[k].at * Vector3(0, 0, half)))
	await w.go(120)
	var at := w.ball
	var after: float = sag.call()
	w.sim.free_world()
	say("bridge", at.z < -22 and absf(at.y - R) < 0.1 and rest < -0.05 and rest > -2 and low > -2 and gap < 0.08, "crossed to z %.2f y %.2f, lowest %.2f; sag %.3f at rest, %.3f after, hinge gap %.4f" % [at.z, at.y, low, -rest, -after, gap])


# Rails down a gap, off a higher platform's wall onto a lower one's top, on two rails or one, straight or curved: steered
# along them at half throttle the ball rides down with no upward kick.
func rails() -> void:
	for c: Array in [["straight, 2 rails", 2, 0.0, null], ["straight, 1 rail", 1, 0.0, null], ["curved, 2 rails", 2, 3.0, {"x": 1, "y": -1, "z": -5.6}]]:
		var node := {"x": c[2], "y": -2, "z": -11}
		if c[3]:
			node.mid = c[3]
		var w := world([slab(0, -5, 10, 10, {"y": 2}), piece("rails", 0, -10, {"y": 2, "lines": c[1], "a": "side", "b": "top", "path": [node]}), slab(c[2], -25, 10, 10)], Vector3(0, 2, -2))
		var rings := Level.rings_to_world(w.level.pieces[2], Level.rails_rings(w.level.pieces[2], w.level))
		var kick := 0.0
		for i in 120 * 12:
			var b := w.ball
			if b.z <= -23:
				break
			# Steer along the nearest ring's heading, or straight on off the rails.
			var best := 1.5
			var dir := Vector2(0, -1)
			for q in rings:
				var d := Vector2(q.c.x - b.x, q.c.z - b.z).length()
				if d < best and Vector2(q.d.x, q.d.z).length() > 1e-3:
					best = d
					dir = Vector2(q.d.x, q.d.z).normalized()
			await w.step(0.5, dir.x, dir.y)
			if w.ball.z < -11 and w.ball.z > -20:
				kick = maxf(kick, w.speed.y)
		await w.go(60)
		var at := w.ball
		w.sim.free_world()
		say("rails (%s)" % c[0], at.z < -22 and absf(at.x - c[2]) < 4 and absf(at.y - R) < 0.05 and kick < 0.3, "ended at x %.2f z %.2f y %.2f, biggest upward kick %.2f" % [at.x, at.z, at.y, kick])


# Rails meet platforms square: a side end level into the middle of the wall, a top end straight down into the top, each
# past a level stub at least half a unit long.
func rails_ends() -> void:
	var l := level([slab(0, 0, 8, 8), slab(0, -20, 8, 8, {"y": -2}), piece("rails", 1, -4, {"path": [{"x": -1, "y": -2, "z": -13}], "a": "side", "b": "top"})])
	var c := PackedVector3Array()
	for q in Level.rings_to_world(l.pieces[3], Level.rails_rings(l.pieces[3], l)):
		c.push_back(q.c)
	var stub := func(at: Vector2, dir: Vector2) -> float:
		var best := 0.0
		for k in range(1, c.size()):
			var d := Vector2(c[k].x - c[k - 1].x, c[k].z - c[k - 1].z)
			var near := Vector2(c[k].x, c[k].z).distance_to(at) < 1.2 and Vector2(c[k - 1].x, c[k - 1].z).distance_to(at) < 1.2
			if near and d.length() > 1e-6 and absf(c[k].y - c[k - 1].y) < 1e-4 and absf(absf(d.normalized().dot(dir)) - 1) < 1e-4:
				best = maxf(best, d.length())
		return best
	var into := c[0] - c[1]
	var square := Vector2(into.x, into.y).length() < 1e-4 and into.z > 0.3 and absf(c[1].y + 0.5) < 1e-4
	var last := c[-1] - c[-2]
	var down := Vector2(last.x, last.z).length() < 1e-4 and last.y < 0 and c[-1].y < -2
	var a: float = stub.call(Vector2(1, -4), Vector2(0, 1))
	var b: float = stub.call(Vector2(0, -17), Vector2(1, 13).normalized())
	say("rails-ends", square and down and a > 0.5 and b > 0.5, "side end square %s, top end down %s, level stubs %.2f and %.2f long" % [square, down, a, b])


# The bend that closes two rails' free end catches a coasting ball.
func rails_closed() -> void:
	var w := world([slab(0, 0, 8, 8), piece("rails", 0, -4, {"path": [{"x": 0, "y": -1, "z": -8}], "a": "side", "b": "end"}), slab(0, 30, 4, 4)])
	for i in 1200:
		await w.step(0.5 if w.ball.z > -9 else 0.0)
	var at := w.ball
	w.sim.free_world()
	say("rails-closed", absf(at.x) < 0.3 and at.y > -1 and at.z > -12.5 and at.z < -10, "ball rests at x %.2f y %.2f z %.2f" % [at.x, at.y, at.z])


# A treadmill carries a ball off its far end, and full throttle drives one back up it.
func treadmill() -> void:
	var pieces := [slab(0, 8, 8, 8), slab(0, 0, 8, 8, {"belt": true}), slab(0, -8, 8, 8)]
	var rods: int = Level.belt_rods(level(pieces).pieces[2]).z.size()
	var a := world(pieces, Vector3(0, 0, 10), Vector3(0, 0, 3))
	await a.go(960)
	var left := a.ball
	a.sim.free_world()
	var b := world(pieces, Vector3(0, 0, 10), Vector3(0, 0, -3))
	await b.go(960, 1, 0, 1)
	var back := b.ball
	b.sim.free_world()
	say("treadmill", rods == 7 and left.z < -4.2 and absf(left.y - R) < 0.05 and back.z > 4.2, "%d rods; left on it the ball went to z %.2f y %.2f, driven back up it to z %.2f" % [rods, left.z, left.y, back.z])


# --- Planks ---

# A frozen plank stands until the ball touches it, falls across the gap, and the ball crosses on it.
func plank() -> void:
	var w := world([slab(0, -5, 10, 10), piece("plank", 0, -10, {"w": 4, "h": 10, "freeze": true}), slab(0, -24.5, 10, 10)], Vector3(0, 0, -2))
	var p := w.sim.planks[0]
	await w.go(360)
	var stood := p.at.origin
	var held := p.frozen
	for i in 120 * 12:
		if w.ball.z <= -24:
			break
		await w.step(1)
	await w.go(120)
	var at := w.ball
	var fell := p.at.origin
	w.sim.free_world()
	var ok := held and stood.distance_to(Vector3(0, Level.PLANK_HINGE_H + 5, -10)) < 0.05 and fell.y < 0.6 and fell.z < -14 and at.z < -22 and absf(at.y - R) < 0.1
	say("plank", ok, "stood frozen %s, fell to y %.2f z %.2f, ball crossed to z %.2f y %.2f" % [held, fell.y, fell.z, at.z, at.y])


# The lower of a plank's two tip edges, `h` up its panel.
static func tip(p: Sim.Part, h: float) -> float:
	return minf((p.at * Vector3(0, h, Level.PLANK_T / 2)).y, (p.at * Vector3(0, h, -Level.PLANK_T / 2)).y)


# A side plank swings freely down onto whatever it hits: a lower platform, or a far one at its own height.
func plank_side() -> void:
	for c: Array in [["down", 4.0, 8.0, slab(0, -20.5, 10, 20), Vector2(-0.05, 0.3)], ["across", 0.0, 10.0, slab(0, -24.5, 10, 10), Vector2(-0.05, 0.1)]]:
		var y: float = c[1]
		var w := world([slab(0, -5, 10, 10, {"y": y}), piece("plank", 0, -10, {"y": y, "w": 4, "h": c[2], "side": true, "freeze": true}), c[3]], Vector3(0, y, -2))
		var p := w.sim.planks[0]
		await w.go(240)
		var stood := p.at.origin.y
		for i in 120 * 12:
			if w.ball.z <= -24:
				break
			await w.step(1)
		await w.go(60)
		var at := w.ball
		var low := tip(p, c[2] / 2)
		w.sim.free_world()
		var want: float = y - Level.PLATFORM_EDGE_DROP - Level.PLANK_T / 2 + c[2] / 2
		say("plank-side-" + c[0], absf(stood - want) < 0.05 and low > c[4].x and low < c[4].y and at.z < -22 and absf(at.y - R) < 0.1, "stood at y %.2f, tip came to rest at y %.3f, ball rolled down it to z %.2f y %.2f" % [stood, low, at.z, at.y])


# Pushed inward, a side plank comes to rest leaning over its own platform.
func plank_side_in() -> void:
	var w := world([slab(0, -5, 10, 10), piece("plank", 0, -10, {"w": 4, "h": 6, "side": true})], Vector3(0, 0, -2))
	var p := w.sim.planks[0]
	p.state.angular_velocity = Vector3(2, 0, 0)
	await w.go(1200)
	var top := p.at * Vector3(0, 3, 0)
	var spin := absf(p.state.angular_velocity.x)
	w.sim.free_world()
	say("plank-side-in", top.z > -9.9 and top.y > 0.2 and spin < 0.05, "top at y %.2f z %.2f, spin %.3f" % [top.y, top.z, spin])


# A frozen side plank holds any start angle down to hanging straight down.
func plank_side_tilt() -> void:
	for c: Array in [[135.0, 135.0], [200.0, 180.0]]:
		var w := world([slab(0, -5, 10, 10), piece("plank", 0, -10, {"w": 4, "h": 6, "tilt": c[0], "side": true, "freeze": true})], Vector3(0, 0, -2))
		await w.go(120)
		var p := w.sim.planks[0]
		var at := p.at.origin
		var got := -tilt_of(p)
		w.sim.free_world()
		var a := deg_to_rad(c[1])
		var want := Vector3(0, -(Level.PLATFORM_EDGE_DROP + Level.PLANK_T / 2) + 3 * cos(a), -10 + Level.SIDE_PLANK_HINGE_Z - 3 * sin(a))
		say("plank-side-tilt %d" % c[0], at.distance_to(want) < 0.01 and absf(wrapf(got - c[1], -180, 180)) < 0.5, "held at %.1f degrees, centre y %.3f z %.3f" % [got, at.y, at.z])


# A side plank lying level on a stool wakes when the stool is pushed away and swings down to the floor.
func plank_stool() -> void:
	var w := world([slab(0, -62, 16, 16, {"y": 4, "fences": {"n": true}}), piece("stool", 0, -66.5, {"y": 4, "track": 12}), slab(0, -78, 8, 8, {"y": 6}), piece("plank", 0, -74, {"y": 6, "w": 4, "h": 8, "rot": 180, "tilt": 90, "side": true})], Vector3(-3.5, 4, -60), Vector3(-3.5, 4, -66.5))
	var p: Sim.Part
	for q in w.sim.planks:
		if w.level.pieces[q.index].type == "plank":
			p = q
	await w.go(240)
	var on := tip(p, 4)
	await w.go(600, 1, 1, 0)
	await w.go(600)
	var down := tip(p, 4)
	w.sim.free_world()
	say("plank-stool", on > 5 and down > 3.95 and down < 4.05, "tip at %.3f on the stool, %.3f after it was pushed away" % [on, down])


# A plank's mounts are solid exactly where they are drawn.
func plank_mounts() -> void:
	for on_side: bool in [false, true]:
		var w := world([slab(0, -4 if on_side else -5, 10, 8 if on_side else 10), piece("plank", 0, -8, {"w": 4, "h": 6, "side": on_side, "freeze": true})], Vector3(0, 0, -2))
		await w.step()
		var m := Level.plank_mounts(w.level.pieces[2])[0]
		var hit := w.ray(Vector3(m.at.x, m.at.y, -11), Vector3(0, 0, 1), 5) if on_side else w.ray(Vector3(m.at.x, 3, -8 + m.at.z), Vector3.DOWN, 5)
		var want: float = 3 + m.at.z - m.size.z / 2 if on_side else 3 - (m.at.y + m.size.y / 2)
		w.sim.free_world()
		say("plank-mounts " + ("side" if on_side else "top"), absf(hit - want) < 0.005, "hit at %.4f, drawn at %.4f" % [hit, want])


# A plank in the middle of a platform falls flat, whichever face it is hit from.
func plank_mid() -> void:
	for c: Array in [["front", -2.0, -7.0, -1.0], ["back", -14.0, -8.0, 1.0]]:
		var w := world([slab(0, -10, 10, 20), piece("plank", 0, c[2], {"w": 4, "h": 6, "freeze": true})], Vector3(0, 0, c[1]))
		await w.go(120)
		for i in 960:
			if (w.ball.z + 9) * c[3] > 7:
				break
			await w.step(1, 0, c[3])
		var at := w.sim.planks[0].at.origin
		w.sim.free_world()
		say("plank-mid " + c[0], at.y < 0.5 and (at.z - c[2]) * c[3] > 2, "centre came to y %.2f z %.2f" % [at.y, at.z])


# A raised plank swings past lying flat until its top end meets the floor, its hinge still held up.
func plank_raised() -> void:
	var w := world([slab(0, -4, 24, 24), piece("plank", 0, -2, {"w": 4, "h": 8, "tilt": 30, "base": 1})], Vector3(0, 0, 6))
	await w.go(480)
	var p := w.sim.planks[0]
	var lean := -tilt_of(p)
	var hinge := p.at * Vector3(0, -4, 0)
	w.sim.free_world()
	var want := 90 + rad_to_deg(asin(1.07 / 8))
	say("plank-raised", absf(lean - want) < 1.5 and hinge.distance_to(Vector3(0, 1.07, -2)) < 0.05, "fell to %.1f degrees, want %.1f, hinge at y %.3f" % [lean, want, hinge.y])


# A plank that starts lying flat stays flat and the ball rolls over it.
func plank_flat() -> void:
	var w := world([slab(0, -10, 8, 24), piece("plank", 0, -7, {"w": 4, "h": 6, "tilt": 90, "freeze": true})], Vector3(0, 0, -2))
	var p := w.sim.planks[0]
	await w.go(120)
	var lay := p.at.origin
	for i in 960:
		if w.ball.z <= -18:
			break
		await w.step(1)
	var after := p.at.origin
	var at := w.ball
	w.sim.free_world()
	say("plank-flat", absf(lay.y - Level.PLANK_HINGE_H) < 0.03 and absf(lay.z + 10) < 0.05 and after.y < 0.3 and at.z < -16, "lay at y %.2f z %.2f, ball rolled over to z %.2f" % [lay.y, lay.z, at.z])


# A frozen leaning plank holds its angle untouched and falls flat once the ball reaches it.
func plank_lean() -> void:
	var w := world([slab(0, -10, 8, 24), piece("plank", 0, -7, {"w": 4, "h": 6, "tilt": 45, "freeze": true})], Vector3(0, 0, -2))
	var p := w.sim.planks[0]
	await w.go(360)
	var held := -tilt_of(p)
	for i in 960:
		if w.ball.z <= -18:
			break
		await w.step(1)
	await w.go(120)
	var fell := -tilt_of(p)
	w.sim.free_world()
	say("plank-lean", absf(held - 45) < 0.5 and absf(fell - 90) < 3, "held %.1f degrees, fell to %.1f" % [held, fell])


# A support's pillars beside a platform's edge stop the ball on the platform, give or take one step's travel at impact.
func support() -> void:
	var w := world([slab(0, -10, 10, 20), piece("support", 5, -10, {"w": 6, "h": 8, "rot": 90}), slab(7, -10, 4, 8, {"y": 8})], Vector3(0, 0, -10))
	await w.go(120)
	var far := 0.0
	var low := INF
	for i in 480:
		await w.step(1, 1, 0)
		far = maxf(far, w.ball.x)
		low = minf(low, w.ball.y)
	w.sim.free_world()
	say("support", far < 5 + Level.SUPPORT_GAP - R + Tuning.t.max_speed * STEP and low > 0, "ball stopped at x %.2f" % far)


# Kickers short and long are rolled straight over at any speed.
func kickers() -> void:
	var small := piece("kicker", 0, -9, {"w": 3, "d": 4, "h": 0.7})
	var long := piece("kicker", 0, -10, {"h": 1.5, "flat": 6})
	for c: Array in [["kicker", 2.5, small], ["kicker", 6.5, small], ["long kicker", 2.5, long], ["long kicker", 6.5, long]]:
		var t := Tuning.new()
		t.max_speed = c[1]
		var w := world([slab(0, -12, 10, 30), c[2]], Vector3(0, 0, -2), null, t)
		await w.go(120)
		var high := 0.0
		for i in 1200:
			if w.ball.z <= -18:
				break
			await w.step(1)
			high = maxf(high, w.ball.y)
		await w.go(120)
		var at := w.ball
		w.sim.free_world()
		say("%s at %s" % [c[0], c[1]], at.z < -16 and absf(at.y - R) < 0.1 and high > c[2].h + R - 0.1, "peaked at %.2f, landed at z %.2f y %.2f" % [high, at.z, at.y])


# Rolled straight at a hoop the ball goes through, brushing its rim, without lifting or being knocked far off line.
func hoops() -> void:
	for cap: float in [2.5, 6.5]:
		var t := Tuning.new()
		t.max_speed = cap
		var w := world([slab(0, -12, 10, 30), piece("hoop", 0, -10)], Vector3(0, 0, -2), null, t)
		await w.go(120)
		var high := 0.0
		var wide := 0.0
		for i in 1200:
			if w.ball.z <= -16:
				break
			await w.step(1)
			if w.ball.z < -5:
				high = maxf(high, w.ball.y)
				wide = maxf(wide, absf(w.ball.x))
		var z := w.ball.z
		w.sim.free_world()
		say("hoop at %s" % cap, z <= -16 and high < R + 0.05 and wide < 0.25, "rolled to z %.2f, highest y %.3f, widest x %.3f" % [z, high, wide])


# --- Seesaws and boards ---

func seesaw() -> void:
	var w := world([slab(0, -14, 8, 32), piece("seesaw", 0, -12, {"w": 4, "d": 8, "tilt": 10})], Vector3(0, 0, -2))
	var p := w.sim.planks[0]
	await w.go(120)
	var start := tilt_of(p)
	var high := 0.0
	for i in 1200:
		if w.ball.z <= -22:
			break
		await w.step(1)
		high = maxf(high, w.ball.y)
	await w.go(120)
	var end := tilt_of(p)
	var at := w.ball
	w.sim.free_world()
	say("seesaw", absf(start - 10) < 0.5 and end < -5 and at.z < -20 and absf(at.y - R) < 0.1 and high > 1.5, "held %.1f degrees, tipped to %.1f, ball rode over at y %.2f to z %.2f" % [start, end, high, at.z])


# Nothing hangs under a seesaw: the ball rolls past the axle and tips the lowered end up from beneath.
func seesaw_under() -> void:
	var w := world([slab(0, -14, 8, 32), piece("seesaw", 0, -12, {"w": 4, "d": 8, "tilt": 10})], Vector3(0, 0, -24))
	var low := 99.0
	var high := 0.0
	for i in 600:
		await w.step(1, 0, 1)
		if absf(w.ball.z + 12) < 2:
			high = maxf(high, w.ball.y)
		low = minf(low, tilt_of(w.sim.planks[0]))
	w.sim.free_world()
	say("seesaw-under", high < 0.55 and low < -10, "ball passed the axle at y %.2f and tipped the board to %.1f degrees" % [high, low])


# A one-way seesaw stays level under a ball on its held end and tips under one on the other.
func seesaw_dips() -> void:
	for c: Array in [["+z", "-z", -15.0], ["+z", "+z", -9.0], ["-z", "-z", -15.0], ["-z", "+z", -9.0]]:
		var w := world([slab(0, -14, 8, 32), piece("seesaw", 0, -12, {"w": 4, "d": 8, "dips": c[0]})], Vector3(0, 0, -2))
		w.ball = Vector3(0, 3, c[2])
		var lo := 0.0
		var hi := 0.0
		for i in 240:
			await w.step()
			lo = minf(lo, tilt_of(w.sim.planks[0]))
			hi = maxf(hi, tilt_of(w.sim.planks[0]))
		w.sim.free_world()
		# Positive raises the -z end, so the +z end going down turns it positive.
		var sign := 1.0 if c[0] == "+z" else -1.0
		var down := maxf(hi * sign, lo * sign)
		var up := minf(hi * sign, lo * sign)
		say("seesaw dips %s, ball on %s" % [c[0], c[1]], down > 10 if c[0] == c[1] else up > -0.5 and down < 2, "tilt ran %.1f to %.1f degrees" % [lo, hi])


# A board pushed up under one end lifts only that end; it never slides or turns about the vertical, and falls back.
func board() -> void:
	var w := world([slab(0, -4, 24, 24), piece("board", 0, -6, {"rot": 30})], Vector3(0, 0, 6))
	var p := w.sim.planks[0]
	var end := Level.rot_xz(0, 3.5, 30)
	await w.go(60)
	PhysicsServer3D.body_apply_impulse(p.rid, Vector3(0, 0.18, 0), Vector3(end.x, 0, end.y))
	var slide := 0.0
	var turn := 0.0
	var near := 0.0
	var far := 0.0
	for i in 360:
		await w.step()
		var at := p.at
		slide = maxf(slide, Vector2(at.origin.x, at.origin.z + 6).length())
		turn = maxf(turn, absf(rad_to_deg(atan2(at.basis.z.x, at.basis.z.z)) - 30))
		near = maxf(near, (at * Vector3(0, 0, 3.5)).y)
		far = maxf(far, (at * Vector3(0, 0, -3.5)).y)
	var rest := p.at.origin.y
	w.sim.free_world()
	say("board", slide < 0.01 and turn < 0.5 and near > 0.5 and far < near / 3 and rest < 0.1, "pushed end rose %.2f, other %.2f, slid %.4f, turned %.2f degrees, rests at y %.2f" % [near, far, slide, turn, rest])


# With `freeze` a seesaw and a plank hold their start pose; without it both are live from the start.
func freeze() -> void:
	for on: bool in [true, false]:
		var w := world([slab(0, -4, 24, 24), piece("seesaw", -6, -8, {"w": 4, "d": 8, "tilt": 10, "freeze": on}), piece("plank", 6, -8, {"w": 4, "h": 6, "tilt": 30, "freeze": on})], Vector3(0, 0, 6))
		await w.go(240)
		var board_at := tilt_of(w.sim.planks[0])
		var lean := absf(tilt_of(w.sim.planks[1]))
		var held := w.sim.planks[0].frozen and w.sim.planks[1].frozen
		w.sim.free_world()
		say("freeze %s" % on, held and absf(board_at - 10) < 0.1 and absf(lean - 30) < 0.1 if on else not held and lean > 60, "seesaw at %.1f degrees, plank at %.1f" % [board_at, lean])


# --- Tubes ---

# Held forward the ball climbs a tube four layers up and out, or runs down one, through smooth and sharp elbows alike.
func tube_climbs() -> void:
	for c: Array in [["up-smooth", 1.5, 0.0, 4.0], ["up-sharp", 0.0, 0.0, 4.0], ["down-sharp", 0.0, 4.0, 0.0], ["down-smooth", 1.5, 4.0, 0.0]]:
		var rise: float = c[3] - c[2]
		var w := world([slab(0, -5, 8, 10, {"y": c[2]}), piece("tube", 0, -7, {"y": c[2], "path": [{"x": 0, "y": 0, "z": -6, "bend": c[1]}, {"x": 0, "y": rise, "z": -6, "bend": c[1]}, {"x": 0, "y": rise, "z": -17}]}), slab(0, -30, 8, 24, {"y": c[3]})], Vector3(0, c[2], -2))
		await w.go(120)
		var low := INF
		for i in 120 * 15:
			if w.ball.z <= -26:
				break
			await w.step(1)
			low = minf(low, w.ball.y)
		await w.go(120)
		var at := w.ball
		w.sim.free_world()
		say("tube-" + c[0], at.z < -24 and absf(at.y - (c[3] + R)) < 0.1 and low > minf(c[2], c[3]), "ball came out at y %.2f z %.2f" % [at.y, at.z])


# Let go halfway up a climb and the ball slides back out of the bottom, whichever way round the tube was laid.
func tube_manual() -> void:
	for c: Array in [["manual", piece("tube", 0, -7, {"path": [{"x": 0, "y": 0, "z": -6, "bend": 1.5}, {"x": 0, "y": 4, "z": -6, "bend": 1.5}, {"x": 0, "y": 4, "z": -17}]})],
			["reversed", piece("tube", 0, -24, {"y": 4, "path": [{"x": 0, "y": 0, "z": 11, "bend": 1.5}, {"x": 0, "y": -4, "z": 11, "bend": 1.5}, {"x": 0, "y": -4, "z": 17}]})]]:
		var w := world([slab(0, -5, 8, 10), c[1], slab(0, -30, 8, 24, {"y": 4})], Vector3(0, 0, -2))
		await w.go(120)
		for i in 1200:
			if w.ball.y >= 2.5:
				break
			await w.step(1)
		var reached := w.ball.y
		await w.go(720)
		var at := w.ball
		w.sim.free_world()
		say("tube-" + c[0], reached >= 2.5 and at.y < 0.7 and at.z > -14, "climbed to y %.2f, slid back to y %.2f z %.2f" % [reached, at.y, at.z])


# A tube's outside is solid, and so is the ring round its mouth.
func tube_side() -> void:
	var w := world([slab(0, -8, 8, 16), piece("tube", 0, -2, {"path": [{"x": 0, "y": 0, "z": -12}]})], Vector3(-3, 0, -8))
	await w.go(120)
	var far := -INF
	for i in 480:
		await w.step(1, 1, 0)
		far = maxf(far, w.ball.x)
	w.sim.free_world()
	say("tube-side", far < 0, "tube wall stops the ball at x %.2f" % far)
	w = world([slab(0, -10, 12, 16), piece("tube", 0, -7, {"path": [{"x": 0, "y": 0, "z": -8}]})], Vector3(4, 0, -7.2))
	var near := INF
	for i in 480:
		await w.step(1, -1, 0)
		near = minf(near, Vector2(w.ball.x, w.ball.y - Level.TUBE_R).length())
	w.sim.free_world()
	var want := Level.TUBE_R + Level.TUBE_SOLID_WALL + R - 0.05
	say("tube-collar", near > want, "ball stopped %.2f from the axis, want %.2f or more" % [near, want])


# A smooth path has no corners: rails and a tube turn under 20 degrees from ring to ring, stubs included.
func smooth_paths() -> void:
	var omega: Array = []
	for q: Vector2 in [Vector2(-2, -4), Vector2(-6.5, -4.5), Vector2(-8, -8), Vector2(-6.5, -11.5), Vector2(-2, -12)]:
		omega.append({"x": q.x, "y": -0.5, "z": q.y})
	omega.append({"x": 0, "y": 0, "z": -16})
	var l := level([slab(0, 4, 8, 8), slab(0, -20, 8, 8), piece("rails", 0, 0, {"smooth": true, "a": "side", "b": "side", "path": omega}), piece("tube", 2, 2, {"smooth": true, "path": [{"x": 4, "y": 0, "z": -2}, {"x": 0, "y": 1, "z": -6}, {"x": 4, "y": 1, "z": -10}]})], Vector3(0, 0, 4))
	var worst := func(rings: Array[Geo.Ring]) -> float:
		var out := 0.0
		for i in range(1, rings.size()):
			out = maxf(out, rad_to_deg(rings[i].d.angle_to(rings[i - 1].d)))
		return out
	var a: float = worst.call(Level.rails_rings(l.pieces[3], l))
	var b: float = worst.call(Level.tube_rings(l.pieces[4]))
	say("smooth", a < 20 and b < 20, "sharpest turn %.1f degrees on the rails, %.1f on the tube" % [a, b])


# A segment with a curve point is a true arc that climbs steadily, and the ball rolls round one from mouth to mouth.
func tube_curve() -> void:
	var rings := Level.tube_rings({"path": [{"x": 8.0, "y": 1.0, "z": 0.0, "bend": 0.0, "mid": {"x": 4.0, "y": 0.5, "z": -4.0}}]})
	var off := 0.0
	var climb := 0.0
	for i in rings.size():
		off = maxf(off, absf(Vector2(rings[i].c.x - 4, rings[i].c.z).length() - 4))
		if i > 0:
			var d := rings[i].c.y - rings[i - 1].c.y
			climb = maxf(climb, d if d > -1e-6 else INF)
	say("tube-curve", off < 1e-4 and climb < 0.1, "half circle stays within %.6f of radius 4, climbing at most %.3f a step" % [off, climb])
	var w := world([slab(0, -6, 16, 16), piece("tube", -4, -6, {"path": [{"x": 8, "y": 0, "z": 0, "mid": {"x": 4, "y": 0, "z": -4}}]})], Vector3(-4, 0, -2))
	await w.go(120)
	# Steer like a player following the tube: push the way the ball is already heading.
	var dir := Vector2(0, -1)
	for i in 120 * 12:
		if w.ball.x > 3 and w.ball.z > -3:
			break
		var v := Vector2(w.speed.x, w.speed.z)
		if v.length() > 0.5:
			dir = v.normalized()
		await w.step(1, dir.x, dir.y)
	var at := w.ball
	w.sim.free_world()
	say("tube-u", at.x > 3 and at.z > -3 and absf(at.y - R) < 0.1, "ball rolled round and out at %.2f, %.2f" % [at.x, at.z])


# Fired at a tube's side, top and mouths from rolling height to airborne, fast and slow, the ball never ends up inside
# the wall.
func tube_phasing(k: int) -> void:
	var speed: float = [3.0, 6.0, 10.0][k]
	var shots: Array[Array] = []
	for y: float in [0.55, 0.9, 1.3, 1.8]:
		for deg: float in [-50.0, 0.0, 50.0]:
			var a := deg_to_rad(deg)
			shots.append([Vector3(2.5, y, -11 - 2.5 * sin(a)), Vector3(-cos(a), 0, sin(a)) * speed])
	for x: float in [0.75, 0.95, 1.2]:
		for y: float in [0.55, 1.0, 1.5]:
			shots.append([Vector3(x, y, -3.5), Vector3(0, 0, -speed)])
	shots.append([Vector3(0, 3, -11), Vector3(0, -speed, 0)])
	shots.append([Vector3(0.5, 3, -6.2), Vector3(0, -speed, 0)])
	var w := world([slab(0, -10, 16, 20), piece("tube", 0, -6, {"path": [{"x": 0, "y": 0, "z": -10}]})], Vector3(6, 0, -2))
	var bad := 0
	for s in shots:
		w.ball = s[0]
		w.speed = s[1]
		w.sim.ball.state.angular_velocity = Vector3.ZERO
		var level_v := Vector3(s[1].x, 0, s[1].z).normalized()
		for i in 240:
			await w.step(1 if level_v != Vector3.ZERO else 0, level_v.x, level_v.z)
			var b := w.ball
			var off := Vector2(b.x, b.y - Level.TUBE_R).length()
			# Off the axis by more than a ball in the bore can be, closer than the solid allows.
			if b.z < -6.05 and b.z > -15.95 and off > 0.1 and off < Level.TUBE_R + Level.TUBE_SOLID_WALL + R - 0.08:
				bad += 1
				break
	w.sim.free_world()
	say("tube-phasing at %s" % speed, bad == 0, "%d of %d shots got inside the wall" % [bad, shots.size()])


# --- Moving platforms ---

func mover_schedule() -> void:
	var travel := 8 * (PI / 2)
	var pp := Level.Route.new({"x": 0.0, "y": 0.0, "z": -8.0, "rot": 0.0, "move": {"speed": 2.0, "wait": 1.0, "offset": 0.0, "loop": "pingpong", "stops": [{"x": 0.0, "y": 0.0, "z": -16.0, "wait": 2.0}]}})
	var lp := Level.Route.new({"x": 0.0, "y": 0.0, "z": -8.0, "rot": 0.0, "move": {"speed": 2.0, "wait": 1.0, "offset": 0.0, "loop": "loop", "stops": [{"x": 8.0, "y": 0.0, "z": 0.0, "wait": 0.0}, {"x": 8.0, "y": 0.0, "z": -8.0, "wait": 0.0}]}})
	var off := 0.0
	for c: Array in [[pp, 0.5, Vector3.ZERO], [pp, 1 + travel / 2, Vector3(0, 0, -8)], [pp, 2 + travel, Vector3(0, 0, -16)], [pp, 3 + travel * 1.5, Vector3(0, 0, -8)],
			[pp, 3.5 + 2 * travel, Vector3.ZERO], [pp, 4 + travel * 2.5, Vector3(0, 0, -8)], [lp, 1 + 4 * (PI / 2) * 1.5, Vector3(8, 0, -4)]]:
		off = maxf(off, c[0].offset(c[1]).distance_to(c[2]))
	say("mover-schedule", off < 1e-4, "waits, eased legs, ping-pong and loop land within %.6f" % off)


# A ball parked on a moving platform rides it out and back without sliding off, level or up.
func mover_rides() -> void:
	for c: Array in [["ride", Vector3(0, 0, -16), 8 * (PI / 2)], ["lift", Vector3(0, 4, 0), 2 * (PI / 2)]]:
		var stop: Vector3 = c[1]
		var w := world([slab(0, 2, 8, 4), slab(0, -8, 8, 8, {"move": {"speed": 2, "wait": 1, "stops": [{"x": stop.x, "y": stop.y, "z": stop.z, "wait": 2}]}})], Vector3(0, 0, 2), Vector3(0, 0, -8))
		await w.go(roundi((2 + c[2]) / STEP))
		var out := w.ball.distance_to(Vector3(0, R, -8) + stop)
		await w.go(roundi((1.5 + c[2]) / STEP))
		var home := w.ball.distance_to(Vector3(0, R, -8))
		w.sim.free_world()
		say("mover-" + c[0], out < 0.6 and home < 0.6, "ball rode out (%.2f off centre) and back (%.2f off)" % [out, home])


# What stands on a moving platform rides it, solid where it is and gone from where the level placed it.
func mover_carry() -> void:
	var w := world([slab(0, 2, 8, 4), slab(0, -8, 8, 8, {"move": {"speed": 2, "wait": 1, "stops": [{"x": 0, "y": 0, "z": -16, "wait": 5}]}}), piece("blockade", 0, -8)], Vector3(0, 0, 2))
	await w.go(roundi((2 + 8 * (PI / 2)) / STEP))
	var at_stop := 10 - w.ray(Vector3(0, 10, -24), Vector3.DOWN, 20)
	var at_home := 10 - w.ray(Vector3(0, 10, -8), Vector3.DOWN, 20)
	w.sim.free_world()
	say("mover-carry", absf(at_stop - 1.5) < 0.05 and at_home < -1, "its top at the stop is at %.2f, at home %.2f" % [at_stop, at_home])


# --- Nothing gets inside a platform ---

# The ball, fired at the edge of a raised platform from rolling height to airborne, fast and slow, square on and
# glancing, never ends up inside it.
func phasing(name: String) -> void:
	var at := Vector2(0, 5)
	var out := Vector2(0, -1)
	var ground := slab(0, 0, 40, 40)
	var pieces: Array = []
	var big := piece("curve", -4, 5, {"y": 1, "inner": 2, "outer": 10, "rot": 270})
	match name:
		"slab":
			pieces = [slab(0, 9, 8, 8, {"y": 1})]
		"holed":
			pieces = [slab(0, 9, 8, 8, {"y": 1}), piece("hole", 0, 7, {"y": 1, "w": 2, "d": 2})]
		"curve end":
			pieces = [big]
			at = Vector2(2, 5)
		"curve arc":
			pieces = [big]
			at = Vector2(-2, 7) + Vector2.ONE * (8 * sqrt(0.5))
			out = Vector2.ONE * sqrt(0.5)
		_:
			pieces = [piece("ramp", 0, 12, {"w": 8, "d": 24, "rise": 4})]
			at = Vector2(4, 15 if name == "ramp low" else 17)
			out = Vector2(1, 0)
			ground = slab(12, 12, 16, 40)
	var w := world([ground] + pieces, Vector3(12, 0, 0) if name.begins_with("ramp") else Vector3(0, 0, -12))
	var target: Dictionary = w.level.pieces[2]
	var fp := Level.platform_footprint(target)
	var bad := 0
	var runs := 0
	for y0: float in [0.55, 0.75, 0.95, 1.3]:
		for speed: float in [3.0, 6.0, 10.0]:
			for deg: float in [-50.0, 0.0, 50.0]:
				var h := -out.rotated(deg_to_rad(deg))
				w.ball = Vector3(at.x - h.x * 1.2, y0, at.y - h.y * 1.2)
				w.speed = Vector3(h.x, 0, h.y) * speed
				w.sim.ball.state.angular_velocity = Vector3.ZERO
				runs += 1
				for i in 240:
					await w.step(1, h.x, h.y)
					if _inside(w.level, target, fp, w.ball):
						bad += 1
						break
	w.sim.free_world()
	say("phasing " + name, bad == 0, "%d of %d shots got inside" % [bad, runs])


static func _inside(l: Dictionary, p: Dictionary, fp: Array[PackedVector2Array], b: Vector3) -> bool:
	var top := Level.platform_height_at(p, b.x, b.z)
	if b.y > top - 0.05 or b.y < top - 0.95:
		return false
	var v := Vector2(b.x, b.z)
	for h: Dictionary in l.pieces:
		if h.type == "hole" and Geometry2D.is_point_in_polygon(v, Level.hole_footprint(h)):
			return false
	for q in fp:
		if Geometry2D.is_point_in_polygon(v, q):
			return true
	return false
