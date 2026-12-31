## Rules §8ям.1: the decrees' two sets - the house's for tiers 1-2, the institution's for tiers 3-4; a run draws none
## of a set again till the whole set has been; what it had is the run's own fact (RunState.decrees_had), written as a
## room's decree begins; and tier 4's roles in the institution's decrees (§8яэ.4-5).
extends TestCase

const RunSteps := preload("res://tests/stubs/run_steps.gd")
const DirectorStub := preload("res://tests/stubs/director_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const AUDIT := preload("res://run/decrees/audit.gd")
const SILENCE := preload("res://run/decrees/silence.gd")
const SOURCE := &"test_decree_sets"
const SEEDS := 40
const SEED_BASE := 8800
## The pairs of tiers with one set.
const PAIRS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(3, 4)]

var _scene: MAIN
var _director: RunDirector


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _ids(path: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for room: Dictionary in path["rooms"]:
		var id: StringName = room["decree"]
		if id != &"":
			out.append(id)
	return out


func test_a_set_is_two_tiers_own() -> bool:
	for pair in PAIRS:
		check(not Decree.open_on(pair.x).is_empty(), "control: tier %d has a set" % pair.x)
		check_eq(Decree.open_on(pair.y), Decree.open_on(pair.x), "tiers %d and %d: one set" % [pair.x, pair.y])
		check_eq(Decree.per_tier(pair.y), Decree.per_tier(pair.x), "tiers %d and %d: as many a path" % [pair.x, pair.y])
	check(Decree.per_tier(3) > Decree.per_tier(1), "more of them on the institution's tiers")
	for id in Decree.open_on(1):
		check(not Decree.open_on(3).has(id), "%s in one set only" % id)
	return true


## Every way through the second tier of a pair after one way through the first, over SEEDS runs: none the run had
## while the set has others, by the seed.
func test_a_run_repeats_none_till_the_set_is_out() -> bool:
	for pair in PAIRS:
		var again := 0
		var laid := 0
		for n in SEEDS:
			var run_seed := SEED_BASE + n
			var before := TierPlan.paths_of(run_seed, pair.x)
			var had := _ids(before[n % before.size()])
			var out := Decree.open_on(pair.y).size() - had.size() < Decree.per_tier(pair.y)
			var ways := TierPlan.paths_of(run_seed, pair.y, true, 2, had)
			check_eq(ways, TierPlan.paths_of(run_seed, pair.y, true, 2, had), "seed %d: the same run, the same decrees" % run_seed)
			for way in ways:
				var ids := _ids(way)
				laid += ids.size()
				again += 0 if out else ids.filter(func(id: StringName) -> bool: return had.has(id)).size()
		check(laid > 0, "control: tier %d's decrees laid" % pair.y)
		check_eq(again, 0, "tier %d draws none the run had on tier %d" % [pair.y, pair.x])
	return true


## §8яэ.3: the institution's number is the rule of its tiers, not their luck: nine ways in ten through tier 4 have it
## whole, whatever tier 3 took of the set.
func test_the_last_tier_has_its_number() -> bool:
	var whole := 0
	var ways := 0
	for n in SEEDS:
		var before := TierPlan.paths_of(SEED_BASE + n, 3)
		for way in TierPlan.paths_of(SEED_BASE + n, 4, true, 2, _ids(before[n % before.size()])):
			ways += 1
			whole += 1 if _ids(way).size() == Decree.per_tier(4) else 0
	check(ways > 0 and whole * 10 >= ways * 9, "%d of %d ways through tier 4 with its whole number" % [whole, ways])
	return true


## A set all but out: the tier takes what is left of it first, then the ones the run had.
func test_a_set_out_begins_again() -> bool:
	var ids := Decree.open_on(2)
	var left := ids[0]
	var had := ids.slice(1)
	var with_left := 0
	var with_two := 0
	for n in SEEDS:
		for way in TierPlan.paths_of(SEED_BASE + n, 2, false, 0, had):
			var laid := _ids(way)
			with_left += 1 if laid.has(left) else 0
			with_two += 1 if laid.size() > 1 else 0
			var twice := laid.filter(func(id: StringName) -> bool: return laid.count(id) > 1)
			check(laid.size() <= Decree.per_tier(2) and twice.is_empty(), "seed %d: none twice on a way" % (SEED_BASE + n))
	check(with_left > 0 and with_two > 0, "the one left laid, and the had ones after it (%d, %d)" % [with_left, with_two])
	return true


## The real run: a room's decree begun is written to the run once; the next tier's plan is laid without it.
func test_the_run_keeps_what_it_had() -> bool:
	MAIN.pending_seed = SEED_BASE
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.director
	await RunSteps.past_the_intro(_director)
	check(_director.run.decrees_had.is_empty(), "a new run had none")
	var room := 0
	for index in _director.plan().size():
		if _director.plan().decree_of(index + 1) != &"":
			room = index + 1
			break
	check(room > 0, "control: tier 1 of the run has a decree")
	if room == 0:
		return true
	var id := _director.plan().decree_of(room)
	for time in 2:
		_director.run.room = room
		_director.start_room()
		await physics_frames(3)
		check_eq(_director.run.decrees_had, [id] as Array[StringName], "written as its room begins, once (%d)" % (time + 1))
	_director.services.rooms.enter_tier(2)
	await physics_frames(3)
	check(not _director.plan().decrees().has(id), "tier 2 draws it no more")
	return true


## §8яэ.4: the ones the silence calls are the tier's mass - tier 3's clerk, tier 4's corps de ballet.
## §8яэ.5: tier 4's auditor is an elite of the palace - the room's own first, else the violinist.
func test_the_palace_sends_its_own() -> bool:
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in Roles.TABLE:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	var live := DirectorStub.new()
	add_node(live)
	var silence := SILENCE.new()
	var audit := AUDIT.new()
	for decree: Decree in [silence, audit]:
		decree.director = live
		decree.enemy_scenes = scenes
		add_node(decree)
	audit.layout = RoomTemplates.make(&"t4_corridor_t")
	for row: Array in [[3, Roles.DEPARTMENT], [4, Roles.CORPS]]:
		live.run.level = row[0]
		check_eq(silence.call_scene(), scenes[row[1]], "§8яэ.4 tier %d calls %s" % row)
	for row: Array in [
		[[Roles.CORPS, Roles.BALLERINA], Roles.VIOLIN],
		[[Roles.CORPS, Roles.TRUMPET, Roles.VIOLIN], Roles.TRUMPET],
		[[Roles.PIANO], Roles.PIANO],
	]:
		var wave: Array = (row[0] as Array).map(func(role: StringName) -> Dictionary: return {"role": role, "elite": false})
		audit.compose([wave], 4)
		check_eq(audit.auditor_role(), row[1], "§8яэ.5 tier 4, a room of %s" % [row[0]])
	return true
