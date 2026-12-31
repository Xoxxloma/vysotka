## Extension probe «a new decree» (docs/tasks/112_target_plan.md §1.4; docs/engineering.md §14 П4, П8): a stand-in
## decree rules a room through the extension point alone. Green means, with no file of the game edited:
## 1. the decree is its own script from Decree under tests/extension/ (its order and the tiers it may not go on said in
##    its own file), and its id goes into one tier's row of decrees at run time through the tiers' own entry, taken out
##    after - no constant, ORDER, FROM_TIER or NOT_ON line in decree.gd;
## 2. on the game's defaults that tier's plan lays it on a fighting room by the decrees' rules (§8ям.1), the room's sign
##    and the room's info tell it (RoomInfo.decree), its hooks run through the room's fight and its end.
## Owner: step 3 (the decree's order and bans in its file, its being open only in TierDef).
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PROBE := preload("res://tests/extension/probe_decree.gd")
## Its two signs (§8ям.2: the door's, the HUD's) - its look, made here in memory at the paths the look reads.
const DECREE_LOOK := preload("res://rooms/decree_look.gd")
const DECREE := &"probe_decree"
const PATH := "res://tests/extension/probe_decree.gd"
const TIER := 1
const SOURCE := &"test_extension_decree"
## The seeds the plan's rules are read over, and where a run with it laid is looked for.
const SEEDS := 40
const SEED_BASE := 112400

var _scene: MAIN
var _director: RunDirector
var _started: Array[StringName] = []
var _ended: Array[StringName] = []
var _infos: Array[RoomInfo] = []
var _signs: Array[Texture2D] = []


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null
	_started.clear()
	_ended.clear()
	_infos.clear()
	_signs.clear()
	TierDef.take_decree(TIER, PATH)
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func test_a_new_decree_rules_a_room_by_its_file_and_the_tier_s_row() -> bool:
	var game_ones := Decree.in_order()
	check(not Decree.exists(DECREE) and not Decree.open_on(TIER).has(DECREE), "control: no such decree before")
	TierDef.give_decree(TIER, PATH)
	check(Tiers.def(TIER).decrees.has(DECREE), "tier %d's row given it by the tiers' own entry" % TIER)
	check(Decree.exists(DECREE) and Decree.open_on(TIER).has(DECREE), "open on tier %d" % TIER)
	check(not Decree.open_on(TIER + 1).has(DECREE), "on no other tier (its row only)")
	check_eq(Decree.in_order(), game_ones + ([DECREE] as Array[StringName]), "its file's ORDER: after the game's own")
	var place := Decree.in_order().find(DECREE) + 1
	Tuning.add_modifier(SOURCE, &"decree/force", Tuning.Op.SET, float(place))
	check_eq(Decree.forced(), DECREE, "F1's decree/force %d is it" % place)
	Tuning.remove_modifiers(SOURCE)
	for type: StringName in Decree.ROOM_TYPES:
		check_eq(Decree.fits_room(DECREE, type), type != Tiers.HORDE, "§8ям.1 with its file's NOT_ON: %s" % type)
		check_eq(Decree.fits_room(DECREE, type, true), type != Tiers.HORDE, "§8яю.2: a full alarm's the same: %s" % type)
	check(Decree.fits_room(DECREE, Tiers.ELITE, true) and not Decree.fits_room(DECREE, Tiers.ELITE), "§8яю.2: with an elite only as a full alarm's, its NOT_ON silent")
	check(_laid_by_the_rules(), "§8ям.1: the plan lays it, by the rules")
	var found := _a_run_with_it()
	check(not found.is_empty(), "a run whose tier %d lays it after a fighting room with one door on" % TIER)
	if found.is_empty():
		return true
	_make_signs()
	var run_seed: int = found["seed"]
	await _run(run_seed)
	var room: int = found["room"]
	check_eq(_director.plan().decree_of(room), DECREE, "the director's plan of the run lays it in room %d" % room)
	await _enter(room - 1)
	_director.end_room()
	await physics_frames(2)
	var shown: Array[StringName] = []
	for door in _scene.arena.get_doors():
		shown.append_array(door.get_decrees())
	check(shown.has(DECREE), "§8ям.2 the room's sign on the door before it (%s)" % [shown])
	await _enter(room)
	var decree := _director.decree() as PROBE
	check(decree != null, "§8ям.4 the room's decree: its script, by the plan (%s)" % [_director.decree_id()])
	if decree == null:
		return true
	check_eq(_director.decree_id(), DECREE, "its id")
	check_eq(_started, [DECREE] as Array[StringName], "decree_started once")
	check(not _infos.is_empty() and _infos[-1].decree == DECREE, "the room's info tells it (RoomInfo.decree)")
	var calls := decree.calls
	var before: Array[StringName] = [&"templates", &"shape", &"compose", &"begin", &"tick"]
	for hook in before:
		check(calls.has(hook), "the director called %s (%s)" % [hook, calls])
	check(calls.find(&"templates") < calls.find(&"shape") and calls.find(&"shape") < calls.find(&"begin")
			and calls.find(&"compose") < calls.find(&"begin") and calls.find(&"begin") < calls.find(&"tick"),
			"in order: templates, shape, compose before begin, then the ticks (%s)" % [calls])
	_director.end_room()
	check_eq(_director.state, RunDirector.State.CLEARED, "its waves down: the room cleared")
	check(calls.has(&"cleared"), "cleared() heard")
	await _enter(room + 1)
	check(calls.has(&"end") and calls[-1] == &"end", "end() as the room is left, the last")
	check_eq(_ended, [DECREE] as Array[StringName], "decree_ended once")
	TierDef.take_decree(TIER, PATH)
	check(not Tiers.def(TIER).decrees.has(DECREE) and not Decree.exists(DECREE), "taken out: the tier's own row again")
	check_eq(Decree.in_order(), game_ones, "the game's decrees as they were")
	return true


## §8ям.1 over SEEDS runs of tier TIER, every way through it: never on a horde (its NOT_ON) or out of the ordinary
## fighting rooms, never beside another decree's room or on the tier's first fighting room, once at most on a way - and
## laid on some.
func _laid_by_the_rules() -> bool:
	var laid := 0
	var good := true
	for n in SEEDS:
		for way: Dictionary in TierPlan.paths_of(SEED_BASE + n, TIER):
			var rooms: Array = way["rooms"]
			var first := -1
			var on_way := 0
			for index in rooms.size():
				var type: StringName = rooms[index]["type"]
				if first < 0 and Tiers.FIGHTING.has(type):
					first = index
				if rooms[index]["decree"] != DECREE:
					continue
				on_way += 1
				var beside: bool = (index > 0 and rooms[index - 1]["decree"] != &"") \
						or (index + 1 < rooms.size() and rooms[index + 1]["decree"] != &"")
				good = good and Decree.fits(type) and type != Tiers.HORDE and index != first and not beside
			good = good and on_way <= 1
			laid += on_way
	check(good, "laid only where §8ям.1 and its NOT_ON let it")
	check(laid > 0, "laid on some ways (%d)" % laid)
	return good and laid > 0


## A run's seed whose tier TIER plan (as the director lays it) has it in a room after a fighting room with one door on;
## {seed, room (from 1)}, {} none.
func _a_run_with_it() -> Dictionary:
	for n in SEEDS * 5:
		var run_seed := SEED_BASE + n
		var plan := TierPlan.build(run_seed)
		plan.lay_decrees(run_seed, TierPlan.first_path(run_seed, TIER))
		for index in range(1, plan.size()):
			var after_one_door: bool = Decree.fits(plan.type_of(index)) and not plan.rooms[index - 1]["fork_after"]
			if plan.decree_of(index + 1) == DECREE and after_one_door:
				return {"seed": run_seed, "room": index + 1}
	return {}


## Its door's and HUD's signs at DecreeLook's paths, in memory while the test lasts.
func _make_signs() -> void:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	for small: bool in [false, true]:
		var picture := ImageTexture.create_from_image(image)
		picture.take_over_path(DECREE_LOOK.ICON_PATH % [String(DECREE), "_small" if small else ""])
		_signs.append(picture)


## The real scene, tier 1 from its first room, on the game's defaults (one tier).
func _run(run_seed: int) -> void:
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 1.0)
	MAIN.pending_seed = run_seed
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.director
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	_director.decree_started.connect(func(id: StringName) -> void: _started.append(id))
	_director.decree_ended.connect(func(id: StringName) -> void: _ended.append(id))
	_director.room_started.connect(func(info: RoomInfo) -> void: _infos.append(info))


## Into the tier's room `room` (from 1).
func _enter(room: int) -> void:
	_started.clear()
	_ended.clear()
	_infos.clear()
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
