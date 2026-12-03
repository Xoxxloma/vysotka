# Runs every res://tests/**/test_*.gd that extends TestCase.
#   godot --headless --path game --fixed-fps 60 --script res://tests/test_runner.gd
# Optional filter: append `-- <substring>` to run only matching files; several,
# comma-separated (`-- test_islands,test_vent_`), run the files matching any.
# Exit code: 0 all passed, 1 anything failed or no tests found.
extends SceneTree

const TEST_DIR := "res://tests"
const RUNNER_FILES: PackedStringArray = ["test_runner.gd", "test_case.gd"]
## How many of the slowest tests are listed after the results.
const SLOWEST := 15

var _passed: int = 0
var _failed: int = 0
## Wall seconds of each test (label -> s), for the slowest list at the end.
var _seconds: Dictionary[String, float] = {}


func _initialize() -> void:
	await process_frame
	var filter := ""
	var user_args := OS.get_cmdline_user_args()
	if not user_args.is_empty():
		filter = user_args[0]
	var wanted := filter.split(",", false)
	var files := PackedStringArray()
	for path in _test_files(TEST_DIR):
		if wanted.is_empty() or Array(wanted).any(func(part: String) -> bool: return path.contains(part.strip_edges())):
			files.append(path)
	files.sort()
	# The gate compares this number with passed + failed, so a run that ends early
	# (a test calling quit(), a crash) cannot pass as green.
	var planned := 0
	for path in files:
		planned += maxi(_test_names(load(path) as GDScript).size(), 1)
	print("Planned: %d" % planned)
	for path in files:
		await _run_file(path)
	if files.is_empty():
		_failed += 1
		printerr("FAIL no test files found in %s" % TEST_DIR)
	# Let freed nodes go and the audio server drop its voices before the process ends:
	# a sound still playing at quit is reported as leaked objects and would hide a real leak.
	for i in 4:
		await process_frame
	print("Results: %d passed, %d failed" % [_passed, _failed])
	_print_slowest()
	quit(1 if _failed > 0 else 0)


## The tests that took longest, wall seconds (the check's step has 900 s for all).
func _print_slowest() -> void:
	var labels := _seconds.keys()
	labels.sort_custom(func(a: String, b: String) -> bool: return _seconds[a] > _seconds[b])
	var total := 0.0
	for label: String in labels:
		total += _seconds[label]
	print("Slowest of %.0f s:" % total)
	for label: String in labels.slice(0, SLOWEST):
		print("  %6.1f s  %s" % [_seconds[label], label])


func _test_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.begins_with("test_") and file.get_extension() == "gd" and not RUNNER_FILES.has(file):
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_test_files(dir.path_join(sub)))
	return out


func _test_names(script: GDScript) -> PackedStringArray:
	var names := PackedStringArray()
	if script == null:
		return names
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_") and not names.has(method_name):
			names.append(method_name)
	return names


func _run_file(path: String) -> void:
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_failed += 1
		printerr("FAIL %s: script does not compile" % path)
		return
	var instance: Variant = script.new()
	if not instance is TestCase:
		_failed += 1
		printerr("FAIL %s: must extend TestCase" % path)
		return
	var test_case: TestCase = instance
	test_case.tree = self
	var names := _test_names(script)
	if names.is_empty():
		_failed += 1
		printerr("FAIL %s: no test_* methods" % path)
		return
	for method_name in names:
		var label := "%s::%s" % [path.get_file(), method_name]
		# Printed before the call: a test that hangs is the last "run" line in the log.
		print("run  %s" % label)
		test_case.pin()
		var started := Time.get_ticks_msec()
		var result: Variant = await test_case.call(method_name)
		_seconds[label] = (Time.get_ticks_msec() - started) / 1000.0
		if result is bool and result == false:
			test_case.failures.append("returned false (a test must end with `return true`)")
		elif result is not bool:
			test_case.failures.append("did not finish (runtime error or missing `return true`)")
		elif test_case.checks == 0:
			test_case.failures.append("made no checks")
		if test_case.failures.is_empty():
			_passed += 1
			print("ok   %s" % label)
		else:
			_failed += 1
			for failure in test_case.failures:
				printerr("FAIL %s: %s" % [label, failure])
		test_case.cleanup()
		# The pins go even when a file's cleanup does not call its super (the
		# runner names no autoload: it compiles before them).
		test_case.unpin()
		await process_frame
