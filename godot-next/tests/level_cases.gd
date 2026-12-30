extends RefCounted
# Every level in the catalog: it opens, the ball rests in its start pad, rolls off it under throttle and keeps to the
# speed cap.

const World := preload("res://tests/world.gd")
const CATALOG: LevelCatalog = preload("res://levels/catalog.tres")

var run: SceneTree


func _init(runner: SceneTree) -> void:
	run = runner


func all() -> Array[Array]:
	var out: Array[Array] = []
	for w in CATALOG.worlds:
		for l in w.levels:
			out.append(["level " + l.id(), opens.bind(l)])
	return out


func opens(entry: LevelEntry) -> void:
	var w := World.new(run, (load(entry.scene) as PackedScene).instantiate())
	var pad := w.piece("Start")
	var way := -pad.global_basis.z
	await w.go(240)
	var rest := w.ball
	var peak := 0.0
	for i in 240:
		await w.step(1, way.x, way.z)
		peak = maxf(peak, Vector2(w.speed.x, w.speed.z).length())
	var rolled := (w.ball - rest).dot(way)
	var goals := w.level.find_children("*", "Goal", true, false).size()
	var warnings := w.level._get_configuration_warnings()
	w.free_world()
	var high := rest.y - pad.global_position.y if is_instance_valid(pad) else rest.y
	run.result("level %s" % entry.id(), absf(high - Start.REST) < 0.02 and rolled > 1 and peak <= Ball.FEEL.max_speed + 0.01 and goals == 1 and warnings.is_empty(), "rests %.3f above its pad, rolled %.2f, peak %.2f" % [high, rolled, peak])
