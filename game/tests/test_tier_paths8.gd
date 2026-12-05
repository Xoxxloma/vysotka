## Task 8 (rules §8б.18-19 after the critic and R-41), the paths with the rewards
## of §8б: the path taken at a fork changes the run up to the next fork - the
## stairs add skirmishes till 3 fighting rooms, one at least; the vents take a
## skirmish out while a fighting room is left, else turn a fight into one; the
## flats turn a skirmish or a fight into an elite room next to no elite. The fork
## builds the three first and writes the hints from them: a hint promises only
## what its path does. No multiplier of the rewards; the enemies' stay.
extends TestCase

const SOURCE := &"test_tier_paths8"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const K := TierPlan.SKIRMISH
const F := TierPlan.FIGHT
const H := TierPlan.HORDE
const E := TierPlan.ELITE
const R := TierPlan.REST

var _director: RunDirector
var _arena: Arena
var _waves: WaveDirector
var _bases: Dictionary = {}
var _edits: Array = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	for key: StringName in _bases:
		Tuning.set_value(key, _bases[key])
	_bases.clear()


## A plan of `types` (rest before the boss and the boss after them), the forks
## after the rooms numbered `forks` (from 1).
func _plan(types: Array[StringName], forks: Array[int]) -> TierPlan:
	var plan := TierPlan.new()
	for index in types.size():
		plan.rooms.append({"type": types[index], "second_half": index >= types.size() / 2, "fork_after": forks.has(index + 1), "ordinal": index + 1})
	plan.rooms.append({"type": TierPlan.REST_BOSS, "second_half": true, "fork_after": false, "ordinal": 0})
	plan.rooms.append({"type": TierPlan.BOSS, "second_half": true, "fork_after": false, "ordinal": 0})
	return plan


func _types(plan: TierPlan) -> Array[StringName]:
	var out: Array[StringName] = []
	for room in plan.rooms:
		out.append(room["type"])
	return out


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func test_the_run_after_a_fork_is_up_to_the_next_fork_or_the_rest_before_the_boss() -> bool:
	var plan := _plan([K, F, K, E, R, F, E, H, K] as Array[StringName], [2, 5])
	check_eq(plan.segment(2), [2, 3, 4] as Array[int], "after the fork of room 2: rooms 3-5 (the rest with the next fork)")
	check_eq(plan.segment(5), [5, 6, 7, 8] as Array[int], "after the last fork: up to the rest before the boss")
	return true


## §8б.18: the stairs - skirmishes till 3 fighting rooms, but one at least (then 4).
func test_the_stairs_add_skirmishes_one_at_least() -> bool:
	for row: Array in [[[F, K, F] as Array[StringName], 1, 4], [[F] as Array[StringName], 2, 3], [[K, F] as Array[StringName], 1, 3]]:
		var types: Array[StringName] = [K]
		types.append_array(row[0])
		var plan := _plan(types, [1, types.size()])
		var edit: Dictionary = plan.plan_fork(1, [TierPlan.STAIRS] as Array[StringName], _rng())[TierPlan.STAIRS]
		check_eq([edit["edit"], edit["count"]], [TierPlan.EDIT_ADD, row[1]], "the stairs over %s" % [row[0]])
		check_eq(TierPlan.hint_8b(edit), "Лестница: больше боёв — больше улучшений и лома", "§8б.18 its hint")
		var size := plan.size()
		plan.apply_edit(edit)
		check_eq(plan.size(), size + int(row[1]), "the rooms added")
		var fighting := plan.segment(1).filter(func(index: int) -> bool: return TierPlan.FIGHTING.has(plan.rooms[index]["type"]))
		check_eq(fighting.size(), row[2], "fighting rooms after: %s" % [_types(plan)])
		check(plan.rooms[plan.segment(1)[-1]]["fork_after"], "the next fork is still after the run's last room")
		check_eq(plan.forks().size(), 2, "and the forks as many")
	return true


## §8б.18-19, R-41: the vents take a skirmish out while a fighting room is left;
## no skirmish - a fight becomes one; nothing - «Вентиляция: тесно, засады».
func test_the_vents_take_a_skirmish_out_or_turn_a_fight_into_one() -> bool:
	var plan := _plan([F, K, F, K] as Array[StringName], [1, 4])
	var edit: Dictionary = plan.plan_fork(1, [TierPlan.VENT] as Array[StringName], _rng())[TierPlan.VENT]
	check_eq(edit["edit"], TierPlan.EDIT_REMOVE, "a skirmish out")
	check_eq(TierPlan.hint_8b(edit), "Вентиляция: быстро, мало боёв, меньше наград", "its hint")
	plan.apply_edit(edit)
	var left := plan.segment(1).map(func(index: int) -> StringName: return plan.rooms[index]["type"])
	check_eq([left.count(F), left.count(K)], [1, 1], "one skirmish fewer: %s" % [_types(plan)])
	check(plan.rooms[plan.segment(1)[-1]]["fork_after"], "the fork after the run's last room still")
	check_eq(plan.forks().size(), 2, "and the forks as many")
	plan = _plan([K, F] as Array[StringName], [1, 2])
	edit = plan.plan_fork(1, [TierPlan.VENT] as Array[StringName], _rng())[TierPlan.VENT]
	check_eq(edit["edit"], TierPlan.EDIT_SIMPLIFY, "R-41 a lone fight: it becomes a skirmish")
	plan.apply_edit(edit)
	check_eq(plan.type_of(2), K, "a skirmish now")
	plan = _plan([F, K, E, H] as Array[StringName], [2, 4])
	edit = plan.plan_fork(2, [TierPlan.VENT] as Array[StringName], _rng())[TierPlan.VENT]
	check_eq(edit["edit"], TierPlan.EDIT_NONE, "only an elite and the horde: nothing")
	check_eq(TierPlan.hint_8b(edit), "Вентиляция: тесно, засады", "§8б.19 its hint promises nothing")
	plan = _plan([F, K] as Array[StringName], [1, 2])
	edit = plan.plan_fork(1, [TierPlan.VENT] as Array[StringName], _rng())[TierPlan.VENT]
	check_eq(edit["edit"], TierPlan.EDIT_NONE, "a lone skirmish: nothing (a fighting room stays)")
	# Never two elites brought together (§8а.3): the skirmish between them stays.
	plan = _plan([F, E, K, E, K] as Array[StringName], [1, 5])
	edit = plan.plan_fork(1, [TierPlan.VENT] as Array[StringName], _rng())[TierPlan.VENT]
	check(edit["edit"] == TierPlan.EDIT_REMOVE and edit["index"] == 4, "the skirmish between the elites stays, the other goes: %s" % [edit])
	for seed_of in 6:
		plan = _plan([F, E, K, E, F] as Array[StringName], [1, 5])
		var rng := _rng()
		rng.seed = seed_of
		edit = plan.plan_fork(1, [TierPlan.VENT] as Array[StringName], rng)[TierPlan.VENT]
		check(edit["edit"] == TierPlan.EDIT_SIMPLIFY and edit["index"] == 4, "the only skirmish between two elites stays: the fight becomes one (seed %d): %s" % [seed_of, edit])
	return true


## §8б.18-19: the flats turn a skirmish or a fight next to no elite into an
## elite room; «аугментация» while fewer than two elites come before it in the
## plan, else «улучшение»; nowhere - «Квартиры: опасности».
func test_the_flats_add_an_elite_where_no_elite_is_next_to_it() -> bool:
	var plan := _plan([K, F, K, K] as Array[StringName], [1, 4])
	var edit: Dictionary = plan.plan_fork(1, [TierPlan.FLATS] as Array[StringName], _rng())[TierPlan.FLATS]
	check_eq(edit["edit"], TierPlan.EDIT_ELITE, "an elite more")
	check(edit["augment"], "none before it: it gives an augmentation")
	check_eq(TierPlan.hint_8b(edit), "Квартиры: лишняя элитка — аугментация, но опасности", "its hint")
	plan.apply_edit(edit)
	check_eq(plan.type_of(int(edit["index"]) + 1), E, "an elite room now")
	plan = _plan([E, R, E, F, K, K] as Array[StringName], [3, 6])
	edit = plan.plan_fork(3, [TierPlan.FLATS] as Array[StringName], _rng())[TierPlan.FLATS]
	check_eq(edit["edit"], TierPlan.EDIT_ELITE, "an elite more")
	check(int(edit["index"]) != 3, "not the fight next to the elite of the room before the fork")
	check_eq(TierPlan.hint_8b(edit), "Квартиры: лишняя элитка — улучшение, но опасности", "two elites before it: an upgrade (§8б.10)")
	plan = _plan([K, E, F, E] as Array[StringName], [1, 4])
	edit = plan.plan_fork(1, [TierPlan.FLATS] as Array[StringName], _rng())[TierPlan.FLATS]
	check_eq(edit["edit"], TierPlan.EDIT_NONE, "every skirmish and fight next to an elite: none")
	check_eq(TierPlan.hint_8b(edit), "Квартиры: опасности", "§8б.19 its hint promises none")
	plan = _plan([F, K, E] as Array[StringName], [1, 2])
	edit = plan.plan_fork(1, [TierPlan.FLATS] as Array[StringName], _rng())[TierPlan.FLATS]
	check_eq(edit["edit"], TierPlan.EDIT_NONE, "the room past the run counted too (its elite)")
	return true


func _build() -> void:
	tree.paused = false
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	for row: Array in [[&"drum/preset", 1.0, 3.0], [&"run/rewards", 1.0, 1.0]]:
		if not _bases.has(row[0]):
			_bases[row[0]] = Tuning.base(row[0], row[1])
		Tuning.set_value(row[0], row[2])
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var player := PlayerStub.new()
	add_node(player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, player, _waves, scenes)
	var drum := DrumController.new()
	add_node(drum)
	_director.bind_drum(drum)
	_edits = []
	_director.path_edited.connect(func(path: StringName, change: String) -> void: _edits.append([path, change]))
	_director.begin(8018)
	await physics_frames(3)


## In a run with §8б: at the fork the doors say what each path does; the one
## taken does it to the plan; the record gets what it did.
func test_at_a_fork_the_hints_say_what_each_path_does_and_the_one_taken_does_it() -> bool:
	await _build()
	check(_director.rewards_on(), "control: §8б")
	var plan := _director.run.tier
	var fork: int = plan.forks()[0]
	_director.run.room = fork
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	check_eq(_director.room_info().get("next_type", &"x"), &"", "§8б.18 the room before a fork does not say the next type: a path may change it")
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			break
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	var edits: Dictionary = _director.get(&"_fork_edits")
	var labels := {}
	for door in _arena.get_doors():
		if door.is_open():
			labels[door.kind] = door.get_label()
	check(labels.size() >= 2, "a fork: %s" % [labels])
	for path: StringName in labels:
		check(edits.has(path), "the fork built what %s does" % path)
		if edits.has(path):
			check_eq(labels[path], TierPlan.hint_8b(edits[path]), "§8б.19 the hint over %s says what it does" % path)
		check(not [TierPlan.hint_of(TierPlan.STAIRS), TierPlan.hint_of(TierPlan.VENT), TierPlan.hint_of(TierPlan.FLATS)].has(labels[path]), "no hint of §8а: %s" % labels[path])
	var taken: StringName = labels.keys()[0]
	var expected := plan.rooms.duplicate(true)
	var mirror := TierPlan.new()
	mirror.rooms.assign(expected)
	mirror.apply_edit(edits[taken])
	_director.call(&"_on_door_entered", taken)
	await physics_frames(3)
	check_eq(_types(plan), _types(mirror), "the plan after the fork as %s does it" % taken)
	check_eq(_edits.size(), 1, "path_edited once")
	if not _edits.is_empty():
		check_eq(_edits[0][0], taken, "for the path taken")
		check_eq(_edits[0][1], TierPlan.edit_text(edits[taken], expected), "with what it did")
	return true


## §8б.18: no multiplier of the rewards; the enemies' multipliers stay (§8а.6).
func test_the_paths_multiply_the_enemies_not_the_rewards() -> bool:
	await _build()
	check_near(TierPlan.creep_scale(TierPlan.STAIRS), TierPlan.tuned(&"tier/count_scale") * 1.3, "the stairs: +30 % creeps")
	check_near(TierPlan.creep_scale(TierPlan.VENT), TierPlan.tuned(&"tier/count_scale") * 0.7, "the vents: -30 %")
	for path in TierPlan.PATHS:
		_director.run.path = path
		check_eq(TierRewards.scrap_for(TierPlan.FIGHT), 10, "the scrap of a fight on %s: 10, as it is" % path)
	return true
