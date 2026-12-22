## Base class for test files: the runner calls each test_* method of every res://tests/**/test_*.gd extending it.
## A test method ends with `return true` (one dying on a runtime error returns null - failed); use the check*
## helpers, never bare assert(); add nodes with add_node() so they are freed after the test.
class_name TestCase
extends RefCounted

var tree: SceneTree
var failures: PackedStringArray = []
var checks: int = 0
## Why the test could not run (pending()): the runner counts it skipped, not passed.
var pendings: PackedStringArray = []

var _nodes: Array[Node] = []


## A test that cannot run yet (docs/engineering.md §8.6): its reason printed, the test counted skipped
## unless one of its checks failed.
func pending(why: String) -> void:
	print("PENDING %s" % why)
	pendings.append(why)


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func check_eq(actual: Variant, expected: Variant, label: String) -> void:
	checks += 1
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [label, expected, actual])


func check_near(actual: float, expected: float, label: String, eps: float = 0.001) -> void:
	checks += 1
	if absf(actual - expected) > eps:
		failures.append("%s: expected %s +- %s, got %s" % [label, expected, eps, actual])


## Adds a node under the root and frees it when the test ends.
func add_node(node: Node) -> Node:
	_nodes.append(node)
	tree.root.add_child(node)
	return node


func frames(count: int = 1) -> void:
	for i in count:
		await tree.process_frame


func physics_frames(count: int = 1) -> void:
	for i in count:
		await tree.physics_frame


func seconds(duration: float) -> void:
	await tree.create_timer(duration, true, true).timeout


## Files whose numbers assume a hero of 100 health (the default is 120) pin it.
const OLD_HERO := {&"player/max_hp": 100.0}

## The shared pins of the test files written before the defaults rule (docs/engineering.md §8.2): set as
## the knobs' base values before each test of a file listed in LEGACY_LIST (so a test's own set_value,
## modifier or pinned() still wins), their bases put back after it. A file not listed - every new one -
## runs on the game's defaults and names its own knobs in pinned(). The list only shrinks (code_rules.py).
##
##
## Each pin turns off what the old files did not know; a test of that system names its own value:
## §8з a run starts in the tier's first room (run/basement 0); §8н.8-9 no story (story/intro 0);
## §8о.4 no Trio entrance (boss/intro 0); §8с.1 one tier (run/tiers 1); §8ю.4 no door's dark (room/fade 0);
## §8р.2 no house reactions (led/reactions 0); §8у tier 2's stand-in boss (t2boss/brigade 0);
## §8ф.1 no roof (run/roof 0, roof/intro 0); §8ш.1 no event rooms (tier/event_rooms 0);
## §8ц.5 the house remembers nothing (house/enabled 0); §8щ.1 no boss trophy (trophy/drop 0);
## §8ч.1 no teacher's note (notes/chance 0); scenes, not comics (story/comics 0); no freight lift (lift/on 0);
## §8ям.4 no decrees (decree/enabled 0); the catalog's upgrade and recharge numbers (upgrade/power 1,
## drum/cooldown_scale 1); no wheel (§8яу.48, drum/wheel 0) and styles' step 1 (§8яс.14, upgrade/styles_step 1);
## §8ян.3 the fused stays put (fused/regroup_sec 0); §8ян.9 waves as the tables (wave/count_scale 1);
## no meeting talks or tour (event/meeting_talks 0, event/tour 0); §8ят no soft start (tier/soft_rooms 0);
## a tier's first track (music/variants 0); no psychosis ladder (psychosis/ladder 0); no tier's wave
## (tier/ramp_* 1, tier/ambush 0, tier/elite_full 0); every card level open (meta/unlock_stage 4);
## any punch cuts a creep's windup (creep/cut_share 1); no growth by stage (stage/*_step 0);
## no easter door (easter/chance 0).
const LEGACY_PINS := {
	&"creep/cut_share": 1.0, &"stage/hp_step": 0.0, &"stage/count_step": 0.0, &"stage/overlap_step": 0.0,
	&"run/basement": 0.0, &"story/intro": 0.0, &"boss/intro": 0.0, &"run/tiers": 1.0,
	&"room/fade": 0.0, &"led/reactions": 0.0, &"t2boss/brigade": 0.0, &"boss2/intro": 0.0, &"run/roof": 0.0,
	&"roof/intro": 0.0, &"tier/event_rooms": 0.0, &"house/enabled": 0.0, &"notes/chance": 0.0,
	&"trophy/drop": 0.0, &"story/comics": 0.0, &"lift/on": 0.0, &"decree/enabled": 0.0, &"upgrade/power": 1.0,
	&"drum/cooldown_scale": 1.0, &"fused/regroup_sec": 0.0, &"wave/count_scale": 1.0, &"event/meeting_talks": 0.0,
	&"event/tour": 0.0, &"upgrade/styles": 0.0, &"upgrade/styles_step": 1.0, &"drum/wheel": 0.0, &"tier/soft_rooms": 0.0,
	&"music/variants": 0.0, &"psychosis/ladder": 0.0, &"tier/ramp_from": 1.0,
	&"tier/ramp_to": 1.0, &"tier/ambush": 0.0, &"tier/elite_full": 0.0, &"meta/unlock_stage": 4.0,
	&"easter/chance": 0.0,
}
const LEGACY_LIST := "res://tests/legacy_pins.txt"

## LEGACY_LIST's paths under res://tests/ (path -> true), read once a process.
static var _legacy_files: Dictionary[String, bool] = {}
static var _legacy_read: bool = false

## key -> its base before the pin (null: nobody had read the knob yet).
var _pinned_was: Dictionary = {}


func pinned() -> Dictionary:
	return {}


## Whether this file runs under LEGACY_PINS: its path listed in LEGACY_LIST.
func is_legacy() -> bool:
	if not _legacy_read:
		_legacy_read = true
		if not FileAccess.file_exists(LEGACY_LIST):
			push_error("TestCase: %s missing - every file runs on the game's defaults" % LEGACY_LIST)
		for line in FileAccess.get_file_as_string(LEGACY_LIST).split("\n"):
			var path := line.strip_edges()
			if not path.is_empty() and not path.begins_with("#"):
				_legacy_files[path] = true
	var own := get_script() as Script
	return own != null and _legacy_files.has(own.resource_path.trim_prefix("res://tests/"))


## §8л.7: every test starts with an empty meta file of its own - nothing carried over from the test before.
## A test with a file of its own sets MetaStore.path over it.
static func meta_test_path() -> String:
	return "user://meta_test_%d.cfg" % OS.get_process_id()


func _clean_meta() -> void:
	if FileAccess.file_exists(meta_test_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(meta_test_path()))
	# The purchases laid on the knobs (MetaPerks.SOURCE) go with the test too.
	var tuning := tree.root.get_node_or_null(^"Tuning") if tree != null else null
	if tuning != null:
		tuning.call(&"remove_modifiers", &"meta")
		# Rules §8с.6: tier 2's numbers (Tiers.SOURCE) too, §8т.1 a fixer's slow (FixerZone.SOURCE).
		tuning.call(&"remove_modifiers", &"tier:2")
		tuning.call(&"remove_modifiers", &"tier:3")  # §8яэ.1 tier 3's (Tiers.SOURCE_T3).
		tuning.call(&"remove_modifiers", &"tier:4")  # tier 4's (Tiers.SOURCE_T4).
		tuning.call(&"remove_modifiers", &"fixer_zone")
		# A room's growth by the house's stage (HouseStage.SOURCE) and a soft room's fall (SoftStart.SOURCE).
		tuning.call(&"remove_modifiers", &"house:stage")
		tuning.call(&"remove_modifiers", &"soft_start")


## Called by the runner before every test. Tuning by the tree, not by its name:
## this file compiles with the runner, before the autoloads exist.
func pin() -> void:
	_clean_meta()
	MetaStore.path = meta_test_path()
	# §8н.15б: every test starts at the settings' defaults, whatever the test before set.
	var settings := tree.root.get_node_or_null(^"Settings") if tree != null else null
	if settings != null and bool(settings.call(&"is_touched")):
		settings.set(&"path", "")
		settings.call(&"reload")
	_pinned_was.clear()
	var knobs := {}
	if is_legacy():
		knobs.merge(LEGACY_PINS)
	knobs.merge(pinned(), true)
	var tuning := tree.root.get_node_or_null(^"Tuning")
	if knobs.is_empty() or tuning == null:
		return
	for key: StringName in knobs:
		_pinned_was[key] = tuning.call(&"base", key, 0.0) if bool(tuning.call(&"has_key", key)) else null
		tuning.call(&"set_value", key, float(knobs[key]))


## Called by the runner after every test (after cleanup()): the pinned bases back.
func unpin() -> void:
	var tuning := tree.root.get_node_or_null(^"Tuning")
	if tuning == null:
		_pinned_was.clear()
		return
	for key: StringName in _pinned_was:
		var was: Variant = _pinned_was[key]
		if was != null:
			tuning.call(&"set_value", key, float(was))
		elif bool(tuning.call(&"has_key", key)):
			tuning.call(&"set_value", key, float(tuning.call(&"default_of", key)))
		else:
			# Never read: the pin waits as a pending value - it must not reach the next file.
			(tuning.get(&"_pending") as Dictionary).erase(key)
	_pinned_was.clear()


## Called by the runner after every test.
func cleanup() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	failures = PackedStringArray()
	pendings = PackedStringArray()
	checks = 0
	_clean_meta()
	MetaStore.path = ""
