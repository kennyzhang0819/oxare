extends SceneTree
# The game's checks, headless: every level loads and plays, and each piece behaves. From the repo root:
#   godot --headless --path godot --fixed-fps 120 --script res://tests/run.gd
# After `--`: `part=1/4` runs a quarter of the cases, `only=tube` those whose name contains it.

# How many cases run at once, each in a world of its own.
const WORKERS := 12
const SUITES := ["res://tests/physics_cases.gd", "res://tests/machine_cases.gd", "res://tests/light_cases.gd", "res://tests/hero_cases.gd", "res://tests/level_cases.gd", "res://tests/style_cases.gd", "res://tests/screen_cases.gd"]

var failed := 0
var passed := 0
var errors := Errors.new()

var _queue: Array[Array] = []
var _busy := 0
# The dials the running cases turned, and what they were.
var _dials := {}
var _usual := {}
# Whether a case that wants the game to itself is running.
var _alone := false
# Held here: a Callable doesn't keep its object alive.
var _suites := []


# Notes script errors, any of which would otherwise just end its case early, unreported.
class Errors:
	extends Logger

	var seen := PackedStringArray()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			seen.append("%s:%d %s" % [file, line, rationale if rationale else code])


func _initialize() -> void:
	OS.add_logger(errors)
	var only := ""
	var part := 1
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
		if a.begins_with("part="):
			part = a.trim_prefix("part=").get_slice("/", 0).to_int()
			parts = a.get_slice("/", 1).to_int()
	var all: Array[Array] = []
	for path: String in SUITES:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			result("script error", false, path + " does not compile")
			continue
		var suite: RefCounted = script.new(self)
		_suites.append(suite)
		all.append_array(suite.all())
	for i in all.size():
		if i % parts == part - 1 and (only == "" or all[i][0].contains(only)):
			_queue.append(all[i])
	# The feel's dials are shared by every world, so cases that turn them run together, after the rest.
	# Those that must run alone come last.
	_queue.sort_custom(func(a: Array, b: Array) -> bool: return [int(_is_alone(a)), str(_dials_of(a))] < [int(_is_alone(b)), str(_dials_of(b))])
	_go_on.call_deferred()


static func _dials_of(case: Array) -> Dictionary:
	return case[2] if case.size() > 2 else {}


static func _is_alone(case: Array) -> bool:
	return case.size() > 3 and case[3]


func _go_on() -> void:
	while _busy < WORKERS and not _queue.is_empty() and not (_alone and _busy > 0):
		_alone = _is_alone(_queue[0])
		if _alone and _busy > 0:
			return
		var dials := _dials_of(_queue[0])
		if dials != _dials:
			if _busy > 0:
				return
			_turn(dials)
		_run(_queue.pop_front())
	if _busy == 0:
		_turn({})
		OS.remove_logger(errors)
		for e in errors.seen:
			result("script error", false, e)
		print("%d ok, %d failed" % [passed, failed])
		quit(1 if failed else 0)


func _turn(dials: Dictionary) -> void:
	for key: String in _usual:
		Ball.FEEL.set(key, _usual[key])
	_usual.clear()
	for key: String in dials:
		_usual[key] = Ball.FEEL.get(key)
		Ball.FEEL.set(key, dials[key])
	_dials = dials
	Ball.FEEL.emit_changed()


func _run(case: Array) -> void:
	_busy += 1
	await physics_frame
	await case[1].call()
	_busy -= 1
	_go_on()


func result(name: String, ok: bool, detail: String) -> void:
	if ok:
		passed += 1
		print("ok %s: %s" % [name, detail])
	else:
		failed += 1
		printerr("FAIL %s: %s" % [name, detail])
