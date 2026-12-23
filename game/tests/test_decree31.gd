## Rules §8ям: the decrees' frame - the class
## (id, from which tier, the room's start and end, the tick), the plan's room
## field `decree`, the knobs `decree/force` 0-7 (§8ям.12а the seventh), `decree/per_tier` 2,
## `decree/enabled` 1 (the tests' 0), the strings' keys of §8ям.3; the
## director makes the room's decree, calls its hooks in order, lets it hold the
## room's clear and ends it with the room; F1's force starts one in the fight
## under way. A test decree (stubs/decree_probe.gd) stands for the six.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PROBE := preload("res://tests/stubs/decree_probe.gd")
## A decree's name, sign and amber (§8ям.2-3).
const DECREE_LOOK := preload("res://rooms/decree_look.gd")
const SOURCE := &"test_decree31"

var _scene: Node
var _director: RunDirector
var _started: Array[StringName] = []
var _ended: Array[StringName] = []
var _infos: Array[RoomInfo] = []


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
	Decree.scripts.clear()
	PROBE.next_places = []
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene, tier 1 from its first room; the probe stands for `ids`.
func _run(ids: Array[StringName], seed: int = 31010) -> void:
	for id in ids:
		Decree.scripts[id] = PROBE
	_knob(&"run/tiers", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	_director.decree_started.connect(func(id: StringName) -> void: _started.append(id))
	_director.decree_ended.connect(func(id: StringName) -> void: _ended.append(id))
	_director.room_started.connect(func(info: RoomInfo) -> void: _infos.append(info))


## The tier's `nth` room (from 1) of a type in `types`; 0 none.
func _room_of(types: Array[StringName], nth: int = 1) -> int:
	var seen := 0
	for index in _director.plan().size():
		if types.has(_director.plan().type_of(index + 1)):
			seen += 1
			if seen == nth:
				return index + 1
	return 0


## Into the tier's room `room` (its signals heard from now on).
func _enter(room: int) -> void:
	_started.clear()
	_ended.clear()
	_infos.clear()
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)


func test_the_knobs_and_their_defaults() -> bool:
	Decree.register()
	check_eq(Tuning.default_of(&"decree/enabled"), 1.0, "§8ям.4 decree/enabled 1 by default")
	check_eq(Tuning.default_of(&"decree/force"), 0.0, "decree/force 0")
	check_eq(Tuning.default_of(&"decree/per_tier"), 2.0, "decree/per_tier 2")
	check(Decree.enabled(), "§8ям.4 a test runs on the game's decrees (no pin)")
	check_eq(Decree.forced(), &"", "no force")
	return true


func test_the_six_their_order_and_tiers() -> bool:
	check_eq(Decree.ORDER, [Decree.CAPITAL, Decree.CROWDING, Decree.FLOOD, Decree.ROULETTE, Decree.JOG, Decree.HEAVY, Decree.APPOINTMENT, Decree.AUDIT, Decree.SILENCE, Decree.RUSH, Decree.OVERTIME] as Array[StringName], "§8ям.4 force's order - §8ям.6-12а, §8яэ (7-11)")
	# §8яп.1: «Очередь» gone.
	var in_rows := range(1, Tiers.MOST + 1).any(func(tier: int) -> bool: return Tiers.def(tier).decrees.has(&"queue"))
	check(not Decree.ORDER.has(&"queue") and not in_rows and not Decree.exists(&"queue"), "§8яп.1 «Очередь» in no list, its script gone")
	check_eq(Strings.of(&"DECREE_QUEUE_NAME"), "DECREE_QUEUE_NAME", "§8яп.1 its strings gone")
	var from := {Decree.CAPITAL: 1, Decree.CROWDING: 1, Decree.FLOOD: 2, Decree.ROULETTE: 2, Decree.JOG: 2, Decree.HEAVY: 1}
	for id: StringName in from:
		var first: int = from[id]
		check_eq(_from_tier(id), first, "the table of tasks/31: %s from tier %d" % [id, first])
		check(first == 1 or not Decree.open_on(first - 1).has(id), "%s shut below" % id)
		check(Decree.open_on(first).has(id) and Decree.open_on(4).has(id), "%s open from it on (tier 3 its own, §8яэ.3)" % id)
	for index in range(0, 9):
		_knob(&"decree/force", float(index))
		var wanted := Decree.ORDER[index - 1] if index >= 1 and index <= Decree.ORDER.size() else &""
		check_eq(Decree.forced(), wanted, "decree/force %d" % index)
		Tuning.remove_modifiers(SOURCE)
	for type: StringName in [Tiers.SKIRMISH, Tiers.FIGHT, Tiers.HORDE]:
		check(Decree.fits(type), "§8ям.1 an ordinary fighting room: %s" % type)
	for type: StringName in [Tiers.ELITE, Tiers.REST, Tiers.REST_BOSS, Tiers.BOSS, Tiers.EVENT]:
		check(not Decree.fits(type), "§8ям.1 never in %s" % type)
	check(not Decree.exists(&"") and not Decree.exists(&"bogus"), "no script for no id")
	check(Decree.make(&"bogus") == null, "nothing made of it")
	return true


func test_the_strings_keys() -> bool:
	for id: StringName in Decree.ORDER:
		var part := String(id).to_upper()
		check_eq(DECREE_LOOK.name_key(id), StringName("DECREE_%s_NAME" % part), "§8ям.3 %s's name" % id)
		check_eq(Decree.rule_key(id), StringName("DECREE_%s_RULE" % part), "%s's rule" % id)
		check(DECREE_LOOK.name_of(id) != String(DECREE_LOOK.name_key(id)), "%s's name in the table" % id)
		check(Decree.rule_of(id) != String(Decree.rule_key(id)), "%s's rule in the table" % id)
		var boards := Decree.board_keys(id)
		check(boards.size() >= 2, "%s: 2-3 board lines (%d)" % [id, boards.size()])
		for n in boards.size():
			check_eq(boards[n], StringName("DECREE_%s_BOARD_%d" % [part, n + 1]), "%s's board line %d" % [id, n + 1])
	return true


func test_the_plans_rooms_have_the_field() -> bool:
	for tier in [1, 2]:
		var plan := TierPlan.build(31010, tier)
		for room in plan.size():
			check(plan.rooms[room].has("decree"), "tier %d room %d: the field" % [tier, room + 1])
			check_eq(plan.decree_of(room + 1), &"", "none laid with decree/enabled 0")
	var plan := TierPlan.new()
	plan.rooms.append({"type": Tiers.FIGHT, "second_half": false, "fork_after": false, "ordinal": 1})
	check_eq(plan.decree_of(1), &"", "a room made elsewhere, no key: none")
	plan.rooms[0]["decree"] = Decree.CROWDING
	check_eq(plan.decree_of(1), Decree.CROWDING, "the field read")
	check_eq(plan.decree_of(0), &"", "out of the plan: none")
	check_eq(plan.decree_of(2), &"", "past it: none")
	plan.apply_edit({"path": Tiers.STAIRS, "edit": TierPlan.EDIT_ADD, "index": 0, "count": 1})
	check(plan.rooms[0].has("decree") and plan.decree_of(1) == &"", "the stairs' skirmish added with no decree")
	return true


func test_a_decrees_own_places() -> bool:
	var only: Array[StringName] = [&"probe_a", &"probe_b"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var used := {}
	for i in 4:
		var pick := TierPlan.pick_room(Tiers.STAIRS, used, rng, 1, false, only)
		check(only.has(pick["template"]), "its own place first: %s" % pick["template"])
		check_eq(pick["path"], Tiers.STAIRS, "the path the player chose")
		used[TierPlan.room_key(pick["template"], pick["mirrored"])] = true
	var after := TierPlan.pick_room(Tiers.STAIRS, used, rng, 1, false, only)
	check(not only.has(after["template"]) and String(after["template"]) != "", "all four had: the path's own (%s)" % after["template"])
	var a := RandomNumberGenerator.new()
	a.seed = 9
	var b := RandomNumberGenerator.new()
	b.seed = 9
	check_eq(TierPlan.pick_room(Tiers.FLATS, {}, a, 1), TierPlan.pick_room(Tiers.FLATS, {}, b, 1, false, []), "none of its own: the pick as before")
	return true


func test_the_director_calls_the_hooks_in_order() -> bool:
	await _run([Decree.CROWDING])
	_knob(&"decree/force", _force(Decree.CROWDING))
	var room := _room_of(Decree.ROOM_TYPES)
	check(room > 0, "a fighting room in the tier")
	await _enter(room)
	var decree := _director.decree()
	check(decree != null, "§8ям.4 force 2: the room's decree")
	if decree == null:
		return true
	check_eq(decree.id, Decree.CROWDING, "the crowding (the probe for it)")
	check_eq(_director.decree_id(), Decree.CROWDING, "its id")
	check_eq(decree.get(&"calls"), [&"templates", &"shape", &"begin", &"tick"] as Array[StringName], "templates, shape, begin, then the ticks")
	check(float(decree.get(&"ticked")) > 0.0, "ticked in the fight")
	check_eq(_started, [Decree.CROWDING] as Array[StringName], "decree_started once")
	check(not _infos.is_empty() and _infos[-1].decree == Decree.CROWDING, "the room's info says it")
	check_eq(Tuning.f(PROBE.KNOB, 2.0), 7.0, "its knob while it lasts")
	var marker: Node3D = decree.get(&"marker")
	check(is_instance_valid(marker) and marker.is_inside_tree(), "its node in the room")
	check(decree.is_inside_tree() and _scene.is_ancestor_of(decree), "the decree under the room")
	check(decree.director == _director and decree.arena != null and decree.player != null and decree.waves != null and decree.layout != null, "it knows the room")
	_director.call(&"end_room")
	check_eq(_director.state, RunDirector.State.CLEARED, "the room cleared")
	check(decree.get(&"calls").has(&"cleared"), "cleared() heard")
	var ticked: float = decree.get(&"ticked")
	await physics_frames(3)
	check_eq(float(decree.get(&"ticked")), ticked, "no tick out of the fight")
	var calls: Array = decree.get(&"calls")
	var started := _started.duplicate()
	_knob(&"decree/force", 0.0)
	await _enter(room + 1)
	check(calls.has(&"end"), "end() as the room is left")
	check_eq(Tuning.f(PROBE.KNOB, 2.0), 2.0, "its knob back")
	check(not is_instance_valid(marker) or not marker.is_inside_tree(), "its node gone")
	check_eq(_ended, [Decree.CROWDING] as Array[StringName], "decree_ended once")
	check_eq(started, [Decree.CROWDING] as Array[StringName], "no other started")
	check(_director.decree() == null, "the next room none (force 0, the plan's none)")
	return true


func test_it_holds_the_rooms_clear_till_released() -> bool:
	await _run([Decree.CROWDING])
	_knob(&"decree/force", _force(Decree.CROWDING))
	await _enter(_room_of(Decree.ROOM_TYPES))
	var decree := _director.decree()
	check(decree != null, "the decree")
	if decree == null:
		return true
	decree.set(&"hold", true)
	_director.call(&"end_room")
	check_eq(_director.state, RunDirector.State.FIGHT, "held: still fighting")
	check(not decree.get(&"calls").has(&"cleared"), "not told")
	decree.release()
	check_eq(_director.state, RunDirector.State.FIGHT, "release while it still holds: nothing")
	decree.set(&"hold", false)
	decree.release()
	check_eq(_director.state, RunDirector.State.CLEARED, "let go: the room clears")
	check(decree.get(&"calls").has(&"cleared"), "cleared() heard")
	return true


func test_f1_force_starts_one_in_the_fight() -> bool:
	await _run([Decree.CROWDING, Decree.JOG])
	await _enter(_room_of(Decree.ROOM_TYPES))
	check(_director.decree() == null, "force 0, the plan's none: no decree")
	_knob(&"decree/force", _force(Decree.JOG))
	await physics_frames(2)
	var jog := _director.decree()
	check(jog != null and jog.id == Decree.JOG, "§8ям.4 force 5 in the fight under way: the jog")
	if jog == null:
		return true
	var jog_calls: Array = jog.get(&"calls")
	check_eq(jog_calls, [&"begin", &"tick"] as Array[StringName], "begun in the built room - no places, no shape")
	Tuning.remove_modifiers(SOURCE)
	_knob(&"decree/force", _force(Decree.CROWDING))
	await physics_frames(2)
	check(jog_calls.has(&"end"), "the jog ended")
	check(_director.decree() != null and _director.decree_id() == Decree.CROWDING, "the crowding in its place")
	check_eq(_started, [Decree.JOG, Decree.CROWDING] as Array[StringName], "each started once")
	check_eq(_ended, [Decree.JOG] as Array[StringName], "the jog's end told")
	Tuning.remove_modifiers(SOURCE)
	check_eq(_director.decree_id(), Decree.CROWDING, "force back to 0: the room keeps it")
	return true


func test_the_plans_decree_and_the_switch() -> bool:
	# §8ям.4 the switch: 0 first, then 1.
	_knob(&"decree/enabled", 0.0)
	await _run([Decree.CROWDING])
	var room := _room_of(Decree.ROOM_TYPES)
	_director.plan().rooms[room - 1]["decree"] = Decree.CROWDING
	await _enter(room)
	check(_director.decree() == null, "decree/enabled 0: the plan's decree not laid")
	_knob(&"decree/enabled", 1.0)
	await _enter(room)
	check(_director.decree() != null and _director.decree_id() == Decree.CROWDING, "decree/enabled 1: the plan's decree")
	var elite := _room_of([Tiers.ELITE])
	if elite > 0:
		_director.plan().rooms[elite - 1]["decree"] = Decree.CROWDING
		await _enter(elite)
		check(_director.decree() == null, "§8ям.1 never in an elite room")
	var rest := _room_of([Tiers.REST])
	if rest > 0:
		_knob(&"decree/force", _force(Decree.CROWDING))
		await _enter(rest)
		check(_director.decree() == null, "a rest: not even by force")
	return true


func test_its_own_places_through_the_director() -> bool:
	await _run([Decree.CROWDING])
	var room := _room_of(Decree.ROOM_TYPES)
	var place := &""
	for path: StringName in Tiers.PATHS:
		for template in TierPlan.pool(path, 1):
			var had: Dictionary = _director.run.tier_used
			if place == &"" and not had.has(TierPlan.room_key(template, false)) and not had.has(TierPlan.room_key(template, true)):
				place = template
	check(place != &"", "a place not had yet")
	PROBE.next_places = [place] as Array[StringName]
	_knob(&"decree/force", _force(Decree.CROWDING))
	await _enter(room)
	check(not _infos.is_empty() and _infos[-1].template == place, "§8ям its templates() picked: %s" % (_infos[-1].template if not _infos.is_empty() else &"-"))
	check(not _infos.is_empty() and _infos[-1].path == _director.run.path, "the path the player chose")
	return true


## F1's number of `id` (§8ям.4: its place in Decree.ORDER, from 1).
static func _force(id: StringName) -> float:
	return float(Decree.ORDER.find(id) + 1)


## The first tier whose row opens `id` (TierDef.decrees); 0 none.
static func _from_tier(id: StringName) -> int:
	for tier in range(1, Tiers.MOST + 1):
		if Decree.open_on(tier).has(id):
			return tier
	return 0
