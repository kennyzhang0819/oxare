extends RefCounted
# Every level in the catalog: it opens, the ball rests in its start pad, rolls off it under throttle and keeps to the
# speed cap until a speed pad has it. Those with a route can be finished.

const World := preload("res://tests/world.gd")
const Routes := preload("res://tests/routes.gd")
const CATALOG: LevelCatalog = preload("res://levels/catalog.tres")

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	var out: Array[Array] = []
	for w in CATALOG.worlds:
		for l in w.levels:
			out.append(["level " + l.id(), opens.bind(l)])
	for id: String in Routes.ROUTES:
		out.append(["play " + id, plays.bind(id)])
	return out


func opens(entry: LevelEntry) -> void:
	var level: Level = (load(entry.scene) as PackedScene).instantiate()
	if level is Room:
		_room_opens(entry, level)
		return
	var w := World.new(run, level)
	var pad := w.piece("Start")
	var way := -pad.global_basis.z
	await w.go(240)
	var rest := w.ball
	var peak := 0.0
	var shot := [false]
	w.node.boosted.connect(func(_way: Vector3) -> void: shot[0] = true)
	for i in 240:
		await w.step(1, way.x, way.z)
		if not shot[0]:
			peak = maxf(peak, Vector2(w.speed.x, w.speed.z).length())
	var rolled := (w.ball - rest).dot(way)
	var goals := w.level.find_children("*", "Goal", true, false).size()
	var warnings := w.level._get_configuration_warnings()
	w.free_world()
	var high := rest.y - pad.global_position.y if is_instance_valid(pad) else rest.y
	var want := Ball.RADIUS if is_instance_valid(pad) and pad.flush else Start.REST
	run.result("level %s" % entry.id(), absf(high - want) < 0.02 and rolled > 1 and peak <= Ball.FEEL.max_speed + 0.01 and goals == 1 and warnings.is_empty(), "rests %.3f above its pad, rolled %.2f, peak %.2f" % [high, rolled, peak])


# A room has a start on the plane and one way out, shut until its stars are collected.
func _room_opens(entry: LevelEntry, room: Room) -> void:
	run.root.add_child(room)
	var start := room.start_place().origin
	var out := room.find_children("*", "Halo", true, false)
	var warnings := room._get_configuration_warnings()
	var ok := out.size() == 1 and absf(start.y) < 0.01 and warnings.is_empty() and (out[0] as Halo).is_open() == (room.stars == 0)
	room.free()
	run.result("level %s" % entry.id(), ok, "starts at %s, %d way out" % [start, out.size()])


func plays(id: String) -> void:
	var w := World.new(run, (load("res://levels/%s.tscn" % id) as PackedScene).instantiate())
	await w.go(60)
	var steps := [0]
	var wrong: String = await Routes.roll(run, w.level, w.node, Routes.ROUTES[id], func() -> void: steps[0] += 1)
	var got := "%d of %d stars" % [w.level.got, w.level.stars]
	w.free_world()
	run.result("play %s" % id, wrong == "", "finished in %.1f s, %s" % [steps[0] * World.STEP, got] if wrong == "" else wrong)
