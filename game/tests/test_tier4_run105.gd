## Task 105.4 (the author: «как доберешь модель - собирай лвл 4», «уровень 4 должен быть
## сильнее уровня 3»; the critic's plan .logs/critic/t105/plan.md §1, §2.1, §3 105.4): tier 4
## «Дворец» in the run - run/tiers 4 by default: the Kadrovik's fall leads up the stairs to
## tier 4, its last room the boss's stub (a horde of the tier's own, till 105.13), its fall up
## the stairs to the roof (level 5); its numbers t4/* (health ×1.8, damage ×1.5), the
## next step of the ladder; no roles of tiers 1-2 on it; its texts the scriptwriter's (105.16).
extends TestCase

const SOURCE := &"test_tier4_run105"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HEAVY := preload("res://run/decrees/heavy.gd")
const SUMMARY := preload("res://run/run_summary.gd")
## The plan's numbers (§2.1, §1).
const HP := 1.8
const CREEP_HP := 1.15
const DMG := 1.5
const FIGHTING := 8
## Tiers 1-2's roles (none on tier 4).
const LOW_ROLES: Array[StringName] = [
	&"creep", &"brute", &"support", &"shooter", &"jumper", &"kamikaze",
	&"shock", &"loader", &"welder", &"inspector", &"fixer", &"fused",
]

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: Node3D
var _ended: Array[Dictionary] = []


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
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with stub enemies (every role's), four tiers and the roof, the run
## beginning in tier `start`'s boss's room (`at_boss`) or on its stairs.
func _build(start: int, at_boss: bool = true, tiers: int = 4) -> void:
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", float(tiers))
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", float(start))
	_knob(&"run/start_at_boss", 1.0 if at_boss else 0.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := PlayerStub.new()
	_player = stub
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	var roles: Array[StringName] = []
	roles.assign(LOW_ROLES)
	roles.append_array(OfficeForce.ROLES)
	roles.append_array(PalaceForce.ROLES)
	for role: StringName in roles:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	_ended = []
	_director.run_ended.connect(func(summary: Dictionary) -> void: _ended.append(summary))


func _clear_room() -> void:
	for step in 1200:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			var hit := HitInfo.make(9999.0, HitInfo.KIND_MELEE)
			# §8яэ.4: the Kadrovik's glass holds every blow - his fall by the game's own kill.
			hit.true_damage = enemy is Kadrovik
			(enemy.get_node(^"Health") as Health).apply_hit(hit)
		await physics_frames(2)
	failures.append("room %d.%d was never cleared" % [_director.run.level, _director.run.room])


func _take_door() -> bool:
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await physics_frames(3)
			return true
	failures.append("no open door")
	return false


## The roles of `rows` (waves of {role, elite}) of tiers 1-2.
static func _low_roles_in(rows: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if LOW_ROLES.has(StringName(enemy["role"])) and not out.has(StringName(enemy["role"])):
				out.append(StringName(enemy["role"]))
	return out


# --- the levels ------------------------------------------------------------------

func test_four_tiers_and_the_roof_by_default() -> bool:
	# Read first: default_of is 0 for a key no one has read in the process yet.
	Tiers.register()
	check_near(Tuning.default_of(&"run/tiers"), 4.0, "105.4 run/tiers 4 by default")
	_knob(&"run/tiers", 4.0)
	_knob(&"run/roof", 1.0)
	check_eq(Tiers.count(), 4, "four tiers")
	check_eq(Tiers.levels(), 5, "four tiers and the roof: five levels")
	check_eq(Tiers.roof_level(), 5, "the roof level 5")
	check(not Tiers.is_roof(4) and Tiers.is_roof(5), "level 4 a tier, 5 the roof")
	check_eq(Tiers.name_of(4), "Дворец", "105.16 its name")
	check_eq(Tiers.name_of(5), "Крыша", "the roof's")
	for n in 6:
		var plan := TierPlan.build(10540 + n, 4)
		var fighting := 0
		for room: Dictionary in plan.rooms:
			fighting += 1 if TierPlan.FIGHTING.has(room["type"]) else 0
			check(not ChiefRoom.is_chief(room), "seed %d: no chief's room on tier 4" % (10540 + n))
		check_eq(plan.type_of(plan.size()), TierPlan.BOSS, "seed %d: its last room a boss's" % (10540 + n))
		check(fighting >= FIGHTING - 1 and fighting <= FIGHTING + 1, "seed %d: §1 eight fighting rooms (a path's fork ±1): %d" % [10540 + n, fighting])
	_knob(&"run/tiers", 3.0)
	check_eq(Tiers.roof_level(), 4, "run/tiers 3: the roof level 4 as before")
	check_eq(Tiers.levels(), 4, "four levels")
	return true


## §2.1: t4/* on every role (one rule for all tiers); the knobs tier 4 has none of tier 3's,
## then tier 2's; on tiers 1-3 none of tier 4's; the roof (level 5) tier 2's.
func test_tier_4_numbers() -> bool:
	_knob(&"run/tiers", 4.0)
	_knob(&"run/roof", 1.0)
	var base_hp := Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"])
	var base_creep := Tuning.f(&"creep/hp", Creep.TUNING[&"creep/hp"])
	check(base_hp > 0.0 and base_creep > 0.0, "control: the roles' health")
	Tiers.apply_numbers(4)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp, HP, "t4/enemy_hp 1.8")
	check_near(Tuning.f(&"creep/hp", Creep.TUNING[&"creep/hp"]) / base_creep, CREEP_HP, "t4/creep_hp 1.15: a series of fists still kills a creep")
	check_near(Tuning.f(&"dept/hp", Department.TUNING_OWN[&"dept/hp"]) / Department.TUNING_OWN[&"dept/hp"], HP, "«Отдел» t4/enemy_hp")
	check_near(Tuning.f(&"dept/damage", Department.TUNING_OWN[&"dept/damage"]) / Department.TUNING_OWN[&"dept/damage"], DMG, "«Отдел»'s blow t4/enemy_dmg 1.5")
	check_near(Tuning.f(&"nomen/hp", Nomenklatura.TUNING_N[&"nomen/hp"]) / Nomenklatura.TUNING_N[&"nomen/hp"], HP, "the Nomenklatura man")
	check(HP / Tiers.tuned(&"t3/enemy_hp") * DMG / Tiers.tuned(&"t3/enemy_dmg") > 1.25, "the author: tier 4 stronger than tier 3 (the ladder alone ~1.29)")
	check_near(Tiers.knob("scrap", 4), 2.5, "t4/scrap 2.5")
	check_near(Tiers.knob("density", 4), 0.9, "t4/density 0.9")
	check_near(Tiers.knob("red_max", 4), Tiers.tuned(&"t3/red_max"), "a number tier 4 has none of: tier 3's")
	check_near(Tiers.knob("belt_speed", 4), Tiers.tuned(&"t2/belt_speed"), "... and none on tier 3 either: tier 2's")
	for tier in [1, 2, 3]:
		Tiers.apply_numbers(tier)
		check(absf(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp - HP) > 0.01, "tier %d: no ×t4/enemy_hp" % tier)
	Tiers.apply_numbers(3)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp, 1.55, "tier 3 its own as before")
	Tiers.apply_numbers(5)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp, Tiers.tuned(&"t2/enemy_hp"), "the roof (level 5) tier 2's numbers")
	_knob(&"run/tiers", 3.0)
	Tiers.apply_numbers(4)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp, Tiers.tuned(&"t2/enemy_hp"), "run/tiers 3: level 4 the roof's, tier 2's")
	Tiers.apply_numbers(1)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]), base_hp, "tier 1: none")
	return true


## §8.1 (the critic's blocker): tier 4's rows hold no roles of tiers 1-2 on any path -
## «Изнанка» the institution's residents, «Театр» and «Парадные» the palace's (105.5).
func test_tier_4_rooms_hold_no_roles_of_tiers_1_2() -> bool:
	_knob(&"run/tiers", 4.0)
	_knob(&"run/roof", 1.0)
	var layout := RoomTemplates.make(&"t4_pillar_hall_v2")
	for path: StringName in [TierPlan.STAIRS, TierPlan.VENT, TierPlan.FLATS]:
		for n in 20:
			var rng := RandomNumberGenerator.new()
			rng.seed = 10550 + n
			var type: StringName = [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.HORDE, TierPlan.ELITE][n % 4]
			var rows := TierPlan.waves_of(type, n % 2 == 0, true, path, TierPlan.elite_role(true, rng), [], 4)
			rows = Workforce.swap(rows)
			rows = TierForce.compose(rows, 4, path, 1 + n % 8, n % 2 == 0, layout)
			check(_low_roles_in(rows).is_empty(), "%s seed %d: no role of tiers 1-2 (%s)" % [path, n, _low_roles_in(rows)])
	var vent := Workforce.swap(TierPlan.waves_of(TierPlan.FIGHT, true, true, TierPlan.VENT, &"", [], 3))
	check(not _low_roles_in(TierForce.compose(vent.duplicate(true), 3, TierPlan.VENT, 3, true, layout)).is_empty(), "control: tier 3's «Пневмопочта» keeps tier 2's workers")
	check_eq(TierForce.heavy(4, layout), OfficeForce.NOMENKLATURA, "Тяжёлое решение on tier 4's open floor: no loader")
	check_eq(TierForce.heavy(4, RoomTemplates.make(&"t4_corridor_t")), OfficeForce.DEPARTMENT, "... in a corridor «Отдел» (no heavy in a corridor)")
	check_eq(HEAVY.heavy_of(2), Tiers.LOADER, "tier 2's the loader as before")
	check_eq(TierForce.mass(4), PalaceForce.CORPS, "105.5 Уплотнение's tenants on tier 4 the corps")
	check_eq(TierForce.mass(2), Tiers.SHOCK, "tier 2's as before")
	return true


## §1: tier 4's places - «Театр» and «Парадные» tier 1's forms as the palace (t4_*),
## «Изнанка» tier 2's ducts; its texts the scriptwriter's (105.16).
func test_tier_4_places_and_texts() -> bool:
	_knob(&"run/tiers", 4.0)
	_knob(&"run/roof", 1.0)
	for path: StringName in [TierPlan.STAIRS, TierPlan.FLATS]:
		var pool := RoomTemplates.tier_pool(path, 4)
		check(not pool.is_empty(), "%s: a pool" % path)
		for id in pool:
			check(String(id).begins_with(RoomTemplates.T4_PREFIX), "%s: %s a palace's place" % [path, id])
			var layout := RoomTemplates.make(id)
			check_eq(layout.id, id, "%s made as tier 4's" % id)
			check(Palace.on(layout) and RoomTemplates.is_fight_id(id), "%s a fight's place of the palace" % id)
			check(not layout.neon, "%s: no house's neon" % id)
	check_eq(RoomTemplates.tier_pool(TierPlan.VENT, 4), RoomTemplates.tier_pool(TierPlan.VENT, 3), "«Изнанка» the ducts")
	check_eq(RoomTemplates.tier_prefix(4), RoomTemplates.T4_PREFIX, "its prefix")
	check_eq(TierPlan.route_key(&"ROUTE_STAIRS_8B", 4), &"ROUTE_T4_THEATRE_8B", "«Театр»")
	check_eq(TierPlan.route_key(&"ROUTE_VENT_NOTHING", 4), &"ROUTE_T4_BACKSTAGE_NOTHING", "«Изнанка»")
	check_eq(TierPlan.route_key(&"ROUTE_FLATS_AUGMENT", 4), &"ROUTE_T4_PARADE_AUGMENT", "«Парадные»")
	check_eq(TierPlan.route_key(&"ROUTE_VENT", 3), &"ROUTE_T3_TUBE", "tier 3's as before")
	check_eq(_sign(4), Strings.of(&"ROUTE_T4_BOSS"), "the door to tier 4's boss: its stub's sign")
	check(_sign(4).contains("аглушка"), "... «заглушка» on it (the critic's §8.7)")
	check_eq(HouseMemory.path_line(&"stairs", 4), &"HOUSE_PATH_T4_THEATRE", "«Дом помнит»: tier 4's path by its name")
	check_eq(HouseMemory.closed_sign(&"vent", 4), Strings.of(&"HOUSE_DOOR_T4_BACKSTAGE"), "its door's sign")
	check_eq(HouseMemory.path_line(&"flats", 2), &"HOUSE_PATH_T2_STORE", "tier 2's as before")
	for set_name: StringName in [LedBoard.T4_STAIRS, LedBoard.T4_HALL, LedBoard.T4_STUB]:
		check(not LedBoard.set_text(set_name).is_empty(), "the notices of %s" % set_name)
	check_eq(MusicVariants.tier_of(4), 3, "tier 4 plays tier 3's tracks till its own (105.17)")
	check_eq(MusicVariants.tier_of(5), 2, "the roof tier 2's as before")
	check_eq(Decree.per_tier(4), 2, "t4/decrees 2")
	for decree in Decree.open_on(4):
		check(Decree.TIER4.has(decree), "on tier 4 only the old six: %s" % decree)
	check(not Decree.open_on(4).is_empty(), "some of them there")
	var bosses: Array = SUMMARY.of({"rooms": [{"tier_type": "boss", "tier": 4, "template": "t4_pillar_hall"}]})["bosses"]
	check_eq(str(bosses[0]["boss"]) if not bosses.is_empty() else "", "t4stub", "the record names tier 4's boss its stub")
	check(SUMMARY.COLUMNS.has("tier4_sec"), "tier 4's time in runs.csv")
	return true


func _sign(tier: int) -> String:
	var doors := load("res://run/director/doors.gd") as GDScript
	return str(doors.call(&"boss_sign", tier))


# --- the run ----------------------------------------------------------------------

## The Kadrovik's fall: up the stairs to tier 4 - not to the roof; its stairs its notices,
## its room 1 a fight of the palace with none of tiers 1-2's roles.
func test_the_kadrovik_leads_to_tier_4() -> bool:
	_knob(&"t2boss/brigade", 1.0)
	_build(3)
	_director.begin(10561)
	await physics_frames(3)
	check_eq(_director.run.level, 3, "control: tier 3")
	check_eq(_arena.layout.id, OfficeRooms.BOSS_HALL_ID, "control: the Kadrovik's hall")
	await _clear_room()
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "the Kadrovik not the run's last boss")
	check(_ended.is_empty(), "no run_ended")
	check_eq(MetaStore.tier_reached(), 4, "tier 4 opened")
	await _take_door()
	await physics_frames(2)
	check(_director.on_stairs(), "the stairs")
	check_eq(_director.run.level, 4, "level 4")
	check(not _director.on_roof(), "not the roof")
	check_eq(_director.board_set(), LedBoard.T4_STAIRS, "tier 4's hall of arrival's notices")
	check_near(Tuning.f(&"dept/hp", Department.TUNING_OWN[&"dept/hp"]) / Department.TUNING_OWN[&"dept/hp"], HP, "its numbers on")
	_director.basement_talk().exit_asked.emit()
	await physics_frames(4)
	check_eq(_director.run.level, 4, "tier 4")
	check_eq(_director.run.room, 1, "its room 1")
	check_eq(_director.state, RunDirector.State.FIGHT, "a fight")
	check_eq(_director.board_set(), LedBoard.T4_HALL, "tier 4's notices")
	var id := String(_arena.layout.id)
	check(id.begins_with(RoomTemplates.T4_PREFIX) or (_director.run.path == TierPlan.VENT and id.begins_with(RoomTemplates.T2_PREFIX)), "a palace's place (or «Изнанка»'s ducts): %s" % id)
	check(_low_roles_in(_director._room_waves).is_empty(), "no role of tiers 1-2: %s" % [_director._room_waves])
	return true


## §5: tier 4's boss's room - the stub's horde of the tier's own in the palace, «заглушка»
## on the boards; its fall a win of tier 4 (the cards' stage 4, the plan's question 1's
## default) and the stairs to the roof (level 5).
func test_tier_4_stub_leads_to_the_roof() -> bool:
	_knob(&"t2boss/brigade", 1.0)
	_build(4)
	_director.begin(10562)
	await physics_frames(3)
	check_eq(_director.run.level, 4, "control: tier 4")
	check_eq(_director.room_type(), TierPlan.BOSS, "control: its boss's room")
	check_eq(_arena.layout.id, RoomTemplates.T4_BOSS, "the stand-in's palace hall")
	check(tree.get_nodes_in_group(Brigade.GROUP).is_empty() and _director.host() == null, "no Brigade, no Host")
	check_eq(_director.board_set(), LedBoard.T4_STUB, "«заглушка» on the boards")
	check(_director._room_waves.size() >= 3, "a horde's waves: %d" % _director._room_waves.size())
	check(_low_roles_in(_director._room_waves).is_empty(), "no role of tiers 1-2: %s" % [_director._room_waves])
	check(not _director.is_last_boss(), "not the run's last boss")
	await _clear_room()
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "won, the run goes on")
	check(_ended.is_empty(), "no run_ended")
	check_eq(MetaStore.count("wins_t4"), 1, "the win of tier 4 kept (the cards' stage 4)")
	check_eq(MetaStore.tier_reached(), 5, "the roof opened")
	await _take_door()
	await physics_frames(2)
	check(_director.on_stairs() and _director.on_roof(), "the roof's stairs")
	check_eq(_director.run.level, 5, "level 5")
	return true


## run/tiers 3: the Kadrovik leads up to the roof (level 4) as before.
func test_three_tiers_as_before() -> bool:
	_knob(&"t2boss/brigade", 1.0)
	_build(3, true, 3)
	_director.begin(10563)
	await physics_frames(3)
	await _clear_room()
	await physics_frames(2)
	await _take_door()
	await physics_frames(2)
	check(_director.on_roof(), "the roof's stairs")
	check_eq(_director.run.level, 4, "level 4 the roof")
	return true
