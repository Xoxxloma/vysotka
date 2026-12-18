## Task 77.6 (docs/tasks/77_playtest_task76.md; the author, playing tier 3: «по пропам все
## неплохо только станки убрать с лвл 2 и вот как раз что то почтовое добавить»): tier 3's
## «Пневмопочта» rooms are tier 2's forms (t2_cable_tunnel, t2_vent_box, t2_tech_floor) and
## took tier 2's machines - the belts and the presses. Tier 3 lays none, in those rooms as in
## its own (t3_*); tier 2 keeps them.
extends TestCase

const SOURCE := &"test_t3_no_machines77"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _arena: Arena


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with stub enemies, three tiers and the roof, the run begun on tier `start`.
func _build(start: int) -> void:
	for pair: Array in [[&"run/structure", 1.0], [&"run/tiers", 3.0], [&"run/roof", 1.0], [&"run/start_tier", float(start)],
			[&"meta/shop", 0.0], [&"wave/spawn_telegraph", 0.0], [&"decree/force", 0.0], [&"t3/chief", 0.0]]:
		_knob(pair[0], pair[1])
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	add_node(stub)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [LevelTable.CREEP, LevelTable.BRUTE, LevelTable.SUPPORT, LevelTable.SHOOTER, LevelTable.JUMPER, LevelTable.KAMIKAZE,
			Tiers.SHOCK, Tiers.LOADER, Tiers.WELDER, Tiers.INSPECTOR, Tiers.FIXER, Tiers.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, waves, scenes)


## Every fighting room of the tier on the vents' path, built by the director: how many
## of them, and how many held a belt or a press.
func _vent_rooms(seed: int) -> Vector2i:
	_director.begin(seed)
	await physics_frames(3)
	var plan: TierPlan = _director.run.tier
	var rooms := 0
	var machines := 0
	for index in plan.size():
		if not TierPlan.FIGHTING.has(plan.type_of(index + 1)):
			continue
		_director.run.path = TierPlan.VENT
		# (The path's three places each time: never used up.)
		_director.run.tier_used = {}
		_director.run.room = index + 1
		_director.call(&"_start_tier_room")
		await physics_frames(2)
		if not String(_arena.layout.id).begins_with(RoomTemplates.T2_PREFIX):
			continue
		rooms += 1
		machines += 1 if not (_arena.layout.belts.is_empty() and _arena.layout.presses.is_empty()) else 0
	return Vector2i(rooms, machines)


func test_tier_3_lays_no_machines() -> bool:
	_build(3)
	var seen := Vector2i.ZERO
	for seed: int in [7701, 7702]:
		seen += await _vent_rooms(seed)
	check_eq(_director.run.level, 3, "control: tier 3")
	check(seen.x >= 4, "control: «Пневмопочта»'s rooms (tier 2's forms) looked at: %d" % seen.x)
	check_eq(seen.y, 0, "none with a belt or a press")
	return true


func test_tier_2_keeps_its_machines() -> bool:
	_build(2)
	var seen: Vector2i = await _vent_rooms(7703)
	check_eq(_director.run.level, 2, "control: tier 2")
	check(seen.y >= 1, "its machines (rooms %d, with machines %d)" % [seen.x, seen.y])
	return true
