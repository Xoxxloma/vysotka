## Base class for test files. The runner picks up every res://tests/**/test_*.gd
## that extends TestCase and calls each method named test_*.
##
## Rules:
##  - a test method ends with `return true` (a test that dies on a runtime error
##    returns null and is reported as failed);
##  - use check*/ helpers, never bare assert();
##  - add nodes with add_node() so they are freed after the test.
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


## Rules §8д.21 (task 13): the drum's loop is the code's default now. A file whose
## tests are about the old presets names the knobs they run under here: set as
## the knobs' base values before each test (so a test's own set_value or modifier
## still wins), their bases put back after it. OLD_PRESETS: the code's defaults
## before task 13.
const OLD_PRESETS := {&"grab/enabled": 1.0, &"drum/preset": 1.0, &"psychosis/bonus_max": 0.5}
## Rules §8яа (task 22): psychosis with a floor and no base is the code's default
## now; a file whose tests are about the old model (the base 3 / 8, the rest's
## share, 70 after the breakdown) pins these.
const OLD_PSYCHOSIS := {&"psychosis/floor_mode": 0.0, &"psychosis/base_normal": 3.0, &"psychosis/base_handmade": 8.0}
## Task 32 (T1): the hero's 120 health is the code's default now (the author's
## balance); a file whose numbers are of a hero of 100 (a glitch's 10 off a full
## 100, the stimulator's 50 + 30) pins it.
const OLD_HERO := {&"player/max_hp": 100.0}

## The shared pins of the test files written before the defaults rule (docs/engineering.md §8.2): set as
## the knobs' base values before each test of a file listed in LEGACY_LIST (so a test's own set_value,
## modifier or pinned() still wins), their bases put back after it. A file not listed - every new one -
## runs on the game's defaults and names its own knobs in pinned(). The list only shrinks (code_rules.py).
##
## Rules §8з (task 15): a run begins in the basement by default; the tests of
## the runs before it start in the tier's first room - a test of the basement
## names `run/basement` 1 in its pinned(). Rules §8н.8-9 (task 19): no story -
## the three there from the first start, no hall (story/intro 0) - and the end
## screen of before (run/end_screen 1); a test of the story names them.
## Rules §8о.4 (task 20): no entrance of the Trio (boss/intro 0) - its tests name it.
## Rules §8с.1 (task 21): one tier - the run ends with the Trio (run/tiers 1);
## a test of tier 2 names run/tiers 2.
## Rules §8ю.4 (task 21): no door's dark (room/fade 0) - the room at once.
## Rules §8р.2 (task 21): the house's reactions off (led/reactions 0) - the
## boards' queues as before; a test of them names it.
## Rules §8у (task 21): tier 2's boss the stand-in (t2boss/brigade 0) - a test
## of the Brigade names it.
## Rules §8ф.1 (task 21): no roof - the last tier's boss ends the run (run/roof 0);
## a test of the roof names run/roof 1; no roof's entrance (roof/intro 0).
## Rules §8ш.1 (task 21): no residents' event rooms (tier/event_rooms 0) - the
## tiers' plans as before; a test of them names it.
## Rules §8ц.5 (task 21): the house remembers nothing (house/enabled 0) - its
## answers off; a test of them names it.
## Rules §8щ.1 (task 21): no boss's trophy (trophy/drop 0) - no container more
## in a boss's room, no door saying «Трофей не взят»; a test of them names it.
## Rules §8ч.1 (task 21): no teacher's note in a cleared room (notes/chance 0)
## - no pickup more by a door; a test of them names it.
## The author's plan 26, А2: the breakthroughs the scenes of task 19, not the
## comics (story/comics 0); a test of the comics names it.
## Task 29: no freight lift through the shafts (lift/on 0) - the rooms as
## before, no lamp's warm light or cabin coming by; a test of the lift names it.
## Task 31 (rules §8ям.4): no decrees laid by the plan (decree/enabled 0) - the
## rooms as before; a decree's test turns it on itself (decree/enabled 1, or
## decree/force N, or RunDirector.start_decree in the room under way).
## Task 33.8: the upgrades and the loop's recharge at the catalog's numbers
## (upgrade/power 1, drum/cooldown_scale 1); a test of the two names its own.
## Rules §8ян.3 (task 33.2): the fused stays where the room put him
## (fused/regroup_sec 0); a test of his move nearer the fight names it. §8ян.9
## (33.13): the waves as many as the tables (wave/count_scale 1, the code's
## 0.85); a test of the cut names it. Task 37.1: a neighbour's greeting at once,
## no meeting talk (event/meeting_talks 0) - his lines as many as before (a
## greeting and LINE_2); a test of the talks names it. The neighbours' tour off
## (event/tour 0: the author's build turns it on); its test names it. §8ят: no
## soft start of tier 1 (tier/soft_rooms 0) - its rooms as before; its test names 3.
## Task 49.P3: no stash between the tiers (stash/on 0) - the stairs' way up to room 1
## as before; its test names it (test_stash49).
## Task 52: a tier's fight plays its first track (music/variants 0), not one of its
## three by the seed; its test names 1 (test_music52).
## Task 58: no psychosis ladder (psychosis/ladder 0) - psychosis as before it (the
## phantoms 3-4 at 70, the glitches and the scrap by 40 and 70); its tests name 1.
## Task 68.2: no tier's wave (tier/ramp_* 1, tier/ambush 0, tier/elite_full 0) - the
## rooms' waves as before; its test names its own (test_tier_wave68).
## Task 67: the cards' levels all open (meta/unlock_stage 4: every card to 3, the
## rungs, the crossings) - the draws as with no curve; a test of the curve names its own.
## Task 78.1: any punch in a creep's windup and lunge cuts it (creep/cut_share 1, the
## code's 0.5); its test names its own. Task 78.3: the house does not grow by the
## stage (stage/hp_step, stage/count_step, stage/overlap_step 0) - the stage 4 above
## is the cards'; its test names its own (test_house_stage78). Task 83: no easter's door
## (easter/chance 0) - the rooms' doors as before; its test names its own (test_easter83).
const LEGACY_PINS := {
	&"creep/cut_share": 1.0, &"stage/hp_step": 0.0, &"stage/count_step": 0.0, &"stage/overlap_step": 0.0,
	&"run/basement": 0.0, &"story/intro": 0.0, &"run/end_screen": 1.0, &"boss/intro": 0.0, &"run/tiers": 1.0,
	&"room/fade": 0.0, &"led/reactions": 0.0, &"t2boss/brigade": 0.0, &"boss2/intro": 0.0, &"run/roof": 0.0,
	&"roof/intro": 0.0, &"tier/event_rooms": 0.0, &"house/enabled": 0.0, &"notes/chance": 0.0,
	&"trophy/drop": 0.0, &"story/comics": 0.0, &"lift/on": 0.0, &"decree/enabled": 0.0, &"upgrade/power": 1.0,
	&"drum/cooldown_scale": 1.0, &"fused/regroup_sec": 0.0, &"wave/count_scale": 1.0, &"event/meeting_talks": 0.0,
	&"event/tour": 0.0, &"upgrade/styles": 0.0, &"upgrade/styles_step": 1.0, &"tier/soft_rooms": 0.0,
	&"stash/on": 0.0, &"music/variants": 0.0, &"psychosis/ladder": 0.0, &"tier/ramp_from": 1.0,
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


## Rules §8л.7 (task 17): every test starts with an empty meta file of its own -
## no scrap, steps, tasks or tier from the test before (meta_headless.cfg would
## carry a purchase on). A test with a file of its own sets MetaStore.path over it.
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
		tuning.call(&"remove_modifiers", &"tier:4")  # Task 105.4 tier 4's (Tiers.SOURCE_T4).
		tuning.call(&"remove_modifiers", &"fixer_zone")


## Called by the runner before every test. Tuning by the tree, not by its name:
## this file compiles with the runner, before the autoloads exist.
func pin() -> void:
	_clean_meta()
	MetaStore.path = meta_test_path()
	# Rules §8н.15б (task 19): every test starts at the settings' defaults - no
	# file, the project's keys, no modifier of theirs - whatever the test before set.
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
