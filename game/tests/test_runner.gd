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
var _skipped: int = 0
## Wall seconds of each test (label -> s), for the slowest list at the end.
var _seconds: Dictionary[String, float] = {}
## Task 32, T5: the game's static caches of assets (models, clips, pictures,
## materials made once and kept for a run's life) - kept for the process's life
## they made one test process hold every asset it ever touched (the full check's
## chunk 1 of 3: 196 -> 2951 MB, six files 2.55 GB of it). Emptied after each
## file, as a fresh run finds them: [script, its static vars]. Only a script
## already loaded (loading one here would load all it preloads); the posters'
## while none of their worker tasks is under way (they write there).
## Emptied only once Godot's memory is past RELEASE_ABOVE_MB after a file: the
## next files find them warm while there is room (emptied after every file, chunk 1
## ran 1477 s against 1113 - its models read again and again). Not BossKnife's
## (its meshes cut once, under a flag of their own). TEST_KEEP_CACHES=1 in the
## environment: kept, as before (a measure's control); TEST_RELEASE_ABOVE=<MB>.
const RELEASE_ABOVE_MB := 1024.0
const CACHES: Array = [
	["res://art/art_model.gd", ["_scenes"]], ["res://art/boss_look.gd", ["_clips"]],
	["res://art/character_visual.gd", ["_lifts", "_foot_cache"]], ["res://art/classic_hall.gd", ["_turned_made"]],
	["res://art/creep_look.gd", ["_runs"]], ["res://art/enemy_line.gd", ["_lined"]],
	# Polish backlog 29 (task 46): the clips made once a model.
	["res://art/brigade_look.gd", ["_kept_clips", "_kept_paces"]], ["res://art/fused_look.gd", ["_kept_clips", "_kept_blows"]],
	["res://art/kamikaze_look.gd", ["_kept_clips"]], ["res://art/ally_look.gd", ["_kept_clips"]], ["res://enemies/host.gd", ["_kept_clips"]],
	# Task 59.8: the shooter's throw on the Brigade's workers.
	["res://enemies/brigade_worker.gd", ["_kept_throws"]],
	["res://art/enemy_portraits.gd", ["_cache", "_distances"]], ["res://art/fixer_look.gd", ["_made"]],
	["res://art/hero_look.gd", ["_retargeted"]], ["res://art/hologram.gd", ["_projector_picture", "_gestures", "_meshes"]],
	["res://art/inspector_look.gd", ["_built"]], ["res://art/loader_look.gd", ["_made"]], ["res://art/neon_look.gd", ["_words"]],
	["res://art/obstacle_look.gd", ["_plinths", "_scenes", "_bounds"]], ["res://art/overlays.gd", ["_shapes"]],
	["res://art/plan_screen.gd", ["_pictures"]], ["res://art/poster_look.gd", ["_pictures", "_baked"]],
	["res://art/prop_light.gd", ["_lifted", "_dimmed"]], ["res://art/roof_look.gd", ["_windows"]],
	["res://art/room_look.gd", ["_tints"]], ["res://art/see_through.gd", ["_shaders"]],
	["res://art/shock_look.gd", ["_made"]], ["res://art/t2_materials.gd", ["_letters", "_paints"]],
	["res://art/toon.gd", ["_made"]], ["res://art/welder_look.gd", ["_made"]],
	["res://enemies/brute_armor.gd", ["_crack_overlays"]],
	["res://rooms/kits/kit.gd", ["_scenes", "_blocks", "_classes"]], ["res://rooms/kits/kit_item.gd", ["_cloths", "_flats"]],
	["res://run/prop_preload.gd", ["_asked", "_held"]], ["res://text/dialogues.gd", ["_portraits"]],
	["res://ui/chamber_icon.gd", ["_textures"]], ["res://ui/hud_dial.gd", ["_fonts"]],
]
## The script whose NUMBERS the game writes on Tuning's bases (_game_writes).
const GAME_WRITES_FROM := "res://drum/drum_presets.gd"
## The drum's note of whose NUMBERS sit on Tuning (DrumController.numbers_of: a
## drum's setup writes its preset's only when the note names another one) - put
## back with Tuning, or a file's drum at the preset of the file before it found
## drum/cooldown 10 where its 6 were (test_qa_loop10, 11 Dec 2026).
const DRUM_NOTE_FROM := "res://drum/drum_controller.gd"
const DRUM_NOTE := &"numbers_of"
## No preset is it: the next drum's setup writes its numbers again.
const DRUM_NOTE_NONE := -99
## MB each cache let go over the run ("file:var" -> MB), for the list at the end.
var _freed: Dictionary[String, float] = {}
var _keep_caches: bool = false
var _release_above: float = RELEASE_ABOVE_MB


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
	_keep_caches = OS.get_environment("TEST_KEEP_CACHES") == "1"
	if OS.get_environment("TEST_RELEASE_ABOVE").is_valid_float():
		_release_above = OS.get_environment("TEST_RELEASE_ABOVE").to_float()
	await _report_memory("(start)", 0.0)
	for path in files:
		var started := Time.get_ticks_msec()
		await _run_file(path)
		var freed := 0.0
		# Its own peak shows here, before the caches go (after them the line is lower).
		var before := _static_mb()
		if not _keep_caches and before > _release_above:
			freed = await _release_caches()
		await _report_memory(path, (Time.get_ticks_msec() - started) / 1000.0, freed, before)
	if files.is_empty():
		_failed += 1
		printerr("FAIL no test files found in %s" % TEST_DIR)
	# Let freed nodes go and the audio server drop its voices before the process ends:
	# a sound still playing at quit is reported as leaked objects and would hide a real leak.
	for i in 4:
		await process_frame
	print("Results: %d passed, %d failed, %d skipped" % [_passed, _failed, _skipped])
	_print_slowest()
	_print_freed()
	quit(1 if _failed > 0 else 0)


## Task 32, T5 (the full check in one process): one line a file - Godot's own
## memory, its objects, resources, nodes and orphan nodes, the file's seconds -
## after two frames (its queued frees gone). check.ps1 reads the `mem ` lines
## (QA): key=value, no spaces in a value.
func _report_memory(path: String, seconds: float, freed: float = 0.0, before: float = -1.0) -> void:
	for i in 2:
		await process_frame
	if before < 0.0:
		before = _static_mb()
	print("mem %s static_mb=%.1f objects=%d resources=%d nodes=%d orphans=%d sec=%.1f freed_mb=%.1f before_mb=%.1f" % [
		path, _static_mb(), int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), seconds, freed, before])


static func _static_mb() -> float:
	return Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0


## T5: CACHES emptied (its file's nodes gone first): the MB let go in all.
func _release_caches() -> float:
	for i in 2:
		await process_frame
	var total := 0.0
	for entry: Array in CACHES:
		var path: String = entry[0]
		if not ResourceLoader.has_cached(path):
			continue
		var script := load(path) as GDScript
		var tasks: Variant = script.get(&"_tasks")
		if tasks is Array and not (tasks as Array).is_empty():
			continue
		for name: String in entry[1]:
			var held: Variant = script.get(name)
			var before := _static_mb()
			if held is Dictionary:
				(held as Dictionary).clear()
			elif held is Array:
				(held as Array).clear()
			else:
				_freed["%s:%s unreachable" % [path.get_file(), name]] = 0.0
				continue
			var freed := before - _static_mb()
			var key := "%s:%s" % [path.get_file(), name]
			_freed[key] = float(_freed.get(key, 0.0)) + freed
			total += freed
	return total


## T5: the caches by the MB they let go over the run, the most first.
func _print_freed() -> void:
	if _keep_caches:
		return
	var keys := _freed.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _freed[a] > _freed[b])
	print("Caches let go:")
	for key: String in keys:
		print("  %8.1f MB  %s" % [_freed[key], key])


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
	var tuning_was := _tuning_state()
	await _run_tests_of(path)
	_tuning_restore(tuning_was, path)


## The lead's order (QA's find, 11 Dec 2026): a file that leaves Tuning's knobs
## moved (a set_value with no way back, a modifier never taken off, the drum's
## preset numbers) changed every file after it - test_more_sfx47 left drum/enabled
## 0 and test_neighbour_tour37 got no psychosis. Tuning as a file found it: the
## bases of the keys read, the values waiting for their key, the modifiers' sources.
## The runner names no autoload (it compiles before them): by the tree.
func _tuning_state() -> Dictionary:
	var tuning := root.get_node_or_null(^"Tuning")
	if tuning == null:
		return {}
	return {
		"values": (tuning.get(&"_values") as Dictionary).duplicate(),
		"pending": (tuning.get(&"_pending") as Dictionary).duplicate(),
		"sources": _modifier_sources(tuning),
		"drum_note": (load(DRUM_NOTE_FROM) as GDScript).get(DRUM_NOTE) if ResourceLoader.has_cached(DRUM_NOTE_FROM) else null,
	}


## Tuning put back as file `path` found it (`was`, _tuning_state()), a line
## «tuning: <file> left <what>» for each thing it left moved - a print, not an
## error: the gate stays green, the file is there to fix. A key first read in the
## file stays read (its default_of() is not 0 again), at its default or at the value
## that waited for it. Between the files only: within one nothing changes.
func _tuning_restore(was: Dictionary, path: String) -> void:
	var tuning := root.get_node_or_null(^"Tuning")
	if tuning == null or was.is_empty():
		return
	var values: Dictionary = tuning.get(&"_values")
	var defaults: Dictionary = tuning.get(&"_defaults")
	var pending: Dictionary = tuning.get(&"_pending")
	var was_values: Dictionary = was["values"]
	var was_pending: Dictionary = was["pending"]
	var left := PackedStringArray()
	var game_writes := _game_writes()
	for key: StringName in values.keys():
		var back := float(was_values.get(key, was_pending.get(key, defaults.get(key, values[key]))))
		if not is_equal_approx(float(values[key]), back):
			if not game_writes.has(key):
				left.append("%s %s (was %s)" % [key, values[key], back])
			tuning.call(&"set_value", key, back)
	for key: StringName in pending.keys():
		if not was_pending.has(key):
			left.append("%s %s waiting for its key (was none)" % [key, pending[key]])
			pending.erase(key)
		elif not is_equal_approx(float(pending[key]), float(was_pending[key])):
			left.append("%s %s waiting for its key (was %s)" % [key, pending[key], was_pending[key]])
			pending[key] = was_pending[key]
	for key: StringName in was_pending:
		if not pending.has(key) and not values.has(key):
			pending[key] = was_pending[key]
	var sources_was: Dictionary = was["sources"]
	for source: StringName in _modifier_sources(tuning):
		if not sources_was.has(source):
			left.append("the modifiers of %s" % source)
			tuning.call(&"remove_modifiers", source)
	for line in left:
		print("tuning: %s left %s" % [path.get_file(), line])
	_drum_note_restore(was["drum_note"])


## DrumController.numbers_of back as the file found it (`note_was`; null - its script
## not loaded yet: no preset's numbers), with no line, as the numbers themselves.
func _drum_note_restore(note_was: Variant) -> void:
	if not ResourceLoader.has_cached(DRUM_NOTE_FROM):
		return
	var script := load(DRUM_NOTE_FROM) as GDScript
	var back: int = DRUM_NOTE_NONE if note_was == null else int(note_was)
	if int(script.get(DRUM_NOTE)) != back:
		script.set(DRUM_NOTE, back)


## The knobs the game itself writes as a drum is set up (DrumPresets.apply_numbers:
## its NUMBERS, drum/cooldown 6 and the like) - put back with no line, no test's to
## fix. Read only once its script is loaded (a drum was built), as CACHES.
func _game_writes() -> Dictionary:
	if not ResourceLoader.has_cached(GAME_WRITES_FROM):
		return {}
	var numbers: Variant = (load(GAME_WRITES_FROM) as GDScript).get_script_constant_map().get("NUMBERS")
	return numbers if numbers is Dictionary else {}


## The sources of Tuning's modifiers now (source -> true).
static func _modifier_sources(tuning: Node) -> Dictionary:
	var out := {}
	for list: Array in (tuning.get(&"_modifiers") as Dictionary).values():
		for each: Dictionary in list:
			out[each["source"]] = true
	return out


func _run_tests_of(path: String) -> void:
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
		elif test_case.checks == 0 and test_case.pendings.is_empty():
			test_case.failures.append("made no checks")
		if test_case.failures.is_empty() and not test_case.pendings.is_empty():
			# docs/engineering.md §8.6: a pending test is no green one.
			_skipped += 1
			print("skip %s: %s" % [label, "; ".join(test_case.pendings)])
		elif test_case.failures.is_empty():
			_passed += 1
			print("ok   %s" % label)
		else:
			_failed += 1
			for failure in test_case.failures:
				printerr("FAIL %s: %s" % [label, failure])
		# Task 38 (the lead after dev2's find): a test that ends with the tree paused
		# inside a physics tick has its cleanup at the idle frame. Its unpause there
		# let the tick's step run with the tick's flush skipped (the physics server
		# stopped while paused): Godot Physics put each awake RigidBody3D in its state
		# query list a second time - «p_elem->_root» once a body. The game unpauses
		# from its UI, between the ticks.
		if paused and Engine.is_in_physics_frame():
			await process_frame
		test_case.cleanup()
		# The pins go even when a file's cleanup does not call its super (the
		# runner names no autoload: it compiles before them).
		test_case.unpin()
		await process_frame
