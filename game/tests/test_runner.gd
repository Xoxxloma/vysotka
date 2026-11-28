# Runs every res://tests/**/test_*.gd that extends TestCase.
#   godot --headless --path game --fixed-fps 60 --script res://tests/test_runner.gd
# Optional filter: append `-- <substring>` to run only matching files.
# Exit code: 0 all passed, 1 anything failed or no tests found.
extends SceneTree

const TEST_DIR := "res://tests"
const RUNNER_FILES: PackedStringArray = ["test_runner.gd", "test_case.gd"]

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	await process_frame
	var filter := ""
	var user_args := OS.get_cmdline_user_args()
	if not user_args.is_empty():
		filter = user_args[0]
	var files := _test_files(TEST_DIR)
	files.sort()
	var ran := 0
	for path in files:
		if filter != "" and not path.contains(filter):
			continue
		ran += 1
		await _run_file(path)
	if ran == 0:
		_failed += 1
		printerr("FAIL no test files found in %s" % TEST_DIR)
	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _test_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.begins_with("test_") and file.get_extension() == "gd" and not RUNNER_FILES.has(file):
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_test_files(dir.path_join(sub)))
	return out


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
	var names := PackedStringArray()
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_") and not names.has(method_name):
			names.append(method_name)
	if names.is_empty():
		_failed += 1
		printerr("FAIL %s: no test_* methods" % path)
		return
	for method_name in names:
		var label := "%s::%s" % [path.get_file(), method_name]
		var result: Variant = await test_case.call(method_name)
		if result is not bool or result != true:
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
		await process_frame
