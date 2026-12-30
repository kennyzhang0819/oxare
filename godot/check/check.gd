extends SceneTree
# The game's checks, headless: every level loads, draws and starts, each piece behaves, and the editor can edit it.
# From the repo root:
#   godot --headless --path godot --fixed-fps 120 --script res://check/check.gd
# After `--`: `part=1/4` runs a quarter of the cases, `only=tube` those whose name contains it.

const Cases := preload("res://check/cases.gd")
const ScreenCases := preload("res://check/screen_cases.gd")
# How many cases run at once, each in its own physics space.
const WORKERS := 12

var failed := 0
var passed := 0
var _queue: Array[Callable] = []
var _names: Array[String] = []
var _busy := 0
# Held here: a Callable doesn't keep its object alive.
var _cases: Cases
var _screens: ScreenCases


func _initialize() -> void:
	var only := ""
	var part := 1
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
		if a.begins_with("part="):
			part = a.trim_prefix("part=").get_slice("/", 0).to_int()
			parts = a.get_slice("/", 1).to_int()
	Levels.refresh()
	for e in Levels.errors:
		result("levels", false, e)
	_cases = Cases.new(self)
	_screens = ScreenCases.new(self)
	var all := _cases.all() + _screens.all()
	for i in all.size():
		if i % parts == part - 1 and (only == "" or all[i][0].contains(only)):
			_names.append(all[i][0])
			_queue.append(all[i][1])
	for i in mini(WORKERS, _queue.size()):
		_work()
	if _queue.is_empty() and _busy == 0:
		_finish()


func _work() -> void:
	_busy += 1
	while not _queue.is_empty():
		_names.pop_front()
		await _queue.pop_front().call()
	_busy -= 1
	if _busy == 0:
		_finish()


func _finish() -> void:
	print("%d ok, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func result(name: String, ok: bool, detail: String) -> void:
	if ok:
		passed += 1
		print("ok %s: %s" % [name, detail])
	else:
		failed += 1
		printerr("FAIL %s: %s" % [name, detail])
