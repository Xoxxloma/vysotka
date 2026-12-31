## Rules §8яэ.1-2: tier 3 «Отдел учёта» between the Brigade and the roof (run/tiers 3 and more): the Brigade's
## fall leads up to tier 3, its last room the Kadrovik's (§8яэ.4), his fall up to the roof; its numbers t3/*.
## run/tiers 2 keeps the two-tier run (the roof level 3).
extends TestCase

const SOURCE := &"test_tier3_run71"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const DOORS := preload("res://run/director/doors.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: Node3D
var _ended: Array[RunSummary] = []
var _healed: Array[float] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	for connection: Dictionary in Events.player_healed.get_connections():
		if connection["callable"].get_object() == self:
			Events.player_healed.disconnect(connection["callable"])
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director with stub enemies, three tiers and the roof, the run beginning in
## tier `start`'s boss's room.
func _build(start: int, tiers: int = 3) -> void:
	_knob(&"run/tiers", float(tiers))
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", float(start))
	_knob(&"run/start_at_boss", 1.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_knob(&"roof/fall_sec", 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := HeroStub.new()
	_player = stub
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [Roles.CREEP, Roles.BRUTE, Roles.SUPPORT, Roles.SHOOTER, Roles.JUMPER, Roles.KAMIKAZE,
			Roles.SHOCK, Roles.LOADER, Roles.WELDER, Roles.INSPECTOR, Roles.FIXER, Roles.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)
	_ended = []
	_healed = []
	_director.run_ended.connect(func(summary: RunSummary) -> void: _ended.append(summary))
	if not Events.player_healed.is_connected(_on_healed):
		Events.player_healed.connect(_on_healed)


func _on_healed(amount: float) -> void:
	_healed.append(amount)


func _clear_room() -> void:
	for step in 1200:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			var hit := HitInfo.make(9999.0, HitInfo.KIND_MELEE)
			# §8яе.2: the Host takes nothing but his rating's blow (a copy killed).
			if enemy is Host:
				hit.tag = Host.RATING_TAG
			# §8яэ.4: the Kadrovik's glass holds every blow - his fall by the game's own kill.
			hit.true_damage = enemy is Kadrovik
			(enemy.get_node(^"Health") as Health).apply_hit(hit)
		await physics_frames(2)
	failures.append("room %d.%d was never cleared" % [_director.run.level, _director.run.room])


func _take_door() -> bool:
	RunSteps.answer_finds(_director)
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await RunSteps.room_built(_director)
			return true
	failures.append("no open door")
	return false


# --- the levels ------------------------------------------------------------------

func test_three_tiers_and_the_roof_by_default() -> bool:
	# Read first: default_of is 0 for a key no one has read in the process yet.
	Tiers.register()
	# Tier 4 «Театр» after it - run/tiers 4 by default (test_tier4_run105).
	check(Tiers.count() >= 3, "§8яэ.1 tier 3 in the run by default (%d tiers)" % Tiers.count())
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	check_eq(Tiers.count(), 3, "three tiers")
	check_eq(Tiers.levels(), 4, "three tiers and the roof: four levels")
	check_eq(Tiers.roof_level(), 4, "the roof level 4")
	check(not Tiers.is_roof(3) and Tiers.is_roof(4), "level 3 a tier, 4 the roof")
	check_eq(Tiers.name_of(3), "Отдел учёта", "§8ях.1 its name")
	check_eq(Tiers.name_of(4), "Крыша", "the roof's")
	var plan := TierPlan.build(7101, 3)
	check(plan.size() >= 6, "a tier's plan, not the roof's one room: %d" % plan.size())
	check_eq(plan.type_of(plan.size()), Tiers.BOSS, "its last room a boss's")
	_knob(&"run/tiers", 2.0)
	check_eq(Tiers.roof_level(), 3, "run/tiers 2: the roof level 3 as before")
	check_eq(Tiers.levels(), 3, "three levels")
	return true


## §8яэ.1: t3/* on tier 1-2's roles that come up to tier 3 and on tier 3's own six
## (§8ях.2); tier 2's t2/*; the roof keeps the numbers it had after
## tier 2; none on tier 1.
func test_tier_numbers() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	var base_hp := Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"])
	var base_creep := Tuning.f(&"creep/hp", Creep.TUNING[&"creep/hp"])
	check(base_hp > 0.0 and base_creep > 0.0, "control: the roles' health")
	Tiers.apply_numbers(3)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp, 1.55, "§8ях.2 t3/enemy_hp 1.55")
	check_near(Tuning.f(&"creep/hp", Creep.TUNING[&"creep/hp"]) / base_creep, 1.15, "t3/creep_hp 1.15")
	# §8ях.2: tier 3's own six take its multipliers too - «Отдел» (a single a quarter stronger than
	# tier 2's shock-worker) as the others.
	check_near(Tuning.f(&"dept/hp", Department.TUNING_OWN[&"dept/hp"]) / Department.TUNING_OWN[&"dept/hp"], 1.55, "94: «Отдел» t3/enemy_hp (no one-series role)")
	check_near(Tuning.f(&"dept/damage", Department.TUNING_OWN[&"dept/damage"]) / Department.TUNING_OWN[&"dept/damage"], 1.35, "«Отдел»'s blow t3/enemy_dmg")
	check_near(Tuning.f(&"typist/hp", Typist.TUNING_OWN[&"typist/hp"]) / Typist.TUNING_OWN[&"typist/hp"], 1.55, "the typist t3/enemy_hp")
	check_near(Tuning.f(&"typist/letter_damage", Typist.TUNING_OWN[&"typist/letter_damage"]) / Typist.TUNING_OWN[&"typist/letter_damage"], 1.35, "her letters t3/enemy_dmg")
	check_near(Tuning.f(&"nomen/hp", Nomenklatura.TUNING_N[&"nomen/hp"]) / Nomenklatura.TUNING_N[&"nomen/hp"], 1.55, "the Nomenklatura man (TUNING_N)")
	check_near(Tuning.f(&"nomen/damage", Nomenklatura.TUNING_N[&"nomen/damage"]) / Nomenklatura.TUNING_N[&"nomen/damage"], 1.35, "his ram")
	check_near(Tuning.f(&"copier/hp", Copier.TUNING_OWN[&"copier/hp"]) / Copier.TUNING_OWN[&"copier/hp"], 1.55, "the copier")
	check_near(Tuning.f(&"courier/hp", Courier.TUNING[&"courier/hp"]) / Courier.TUNING[&"courier/hp"], 1.15, "the courier falls to one series (§8ях.9): t3/creep_hp")
	check(Tuning.f(&"courier/hp", Courier.TUNING[&"courier/hp"]) < 35.0, "one series of fists (35) still kills him on tier 3")
	check_near(Tuning.f(&"courier/damage", Courier.TUNING[&"courier/damage"]) / Courier.TUNING[&"courier/damage"], 1.35, "his briefcase")
	check_near(Tuning.f(&"shredder/hp", Shredder.TUNING[&"shredder/hp"]) / Shredder.TUNING[&"shredder/hp"], 1.55, "the shredder")
	check_near(Tuning.f(&"shredder/chew_damage", Shredder.TUNING[&"shredder/chew_damage"]) / Shredder.TUNING[&"shredder/chew_damage"], 1.35, "his chew")
	check_near(Tuning.f(&"chief/hp", ChiefOfDepartment.TUNING_C[&"chief/hp"]), ChiefOfDepartment.TUNING_C[&"chief/hp"], "the chief's health his own: no multiplier")
	Tiers.apply_numbers(2)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp, Tiers.tuned(&"t2/enemy_hp"), "tier 2 its t2/enemy_hp, tier 3's gone")
	Tiers.apply_numbers(1)
	check_near(Tuning.f(&"dept/hp", Department.TUNING_OWN[&"dept/hp"]), Department.TUNING_OWN[&"dept/hp"], "tier 1: «Отдел» as it is")
	Tiers.apply_numbers(4)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]) / base_hp, Tiers.tuned(&"t2/enemy_hp"), "the roof (level 4) tier 2's numbers")
	Tiers.apply_numbers(1)
	check_near(Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"]), base_hp, "tier 1: none")
	check_near(Tiers.knob("scrap", 3), 2.0, "t3/scrap 2")
	check_near(Tiers.knob("scrap", 2), Tiers.tuned(&"t2/scrap"), "tier 2 t2/scrap")
	check_near(Tiers.knob("belt_speed", 3), Tiers.tuned(&"t2/belt_speed"), "a number tier 3 has none of: tier 2's")
	return true


# --- the run ----------------------------------------------------------------------

## The Brigade's fall: up the stairs to tier 3 - not to the roof.
func test_the_brigade_leads_to_tier_3() -> bool:
	_build(2)
	_director.begin(7102)
	await physics_frames(3)
	check_eq(_director.run.level, 2, "control: tier 2")
	check_eq(_director.room_type(), Tiers.BOSS, "control: its boss's room")
	await _clear_room()
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "the Brigade not the run's last boss")
	check(_ended.is_empty(), "no run_ended")
	var health: Health = _player.get(&"health")
	health.apply_hit(HitInfo.make(80.0, HitInfo.KIND_MELEE))
	_healed.clear()
	# The stairs heal tier/rest_heal (the doctor's «Отдых», here 20) on top of their own
	# t2/stair_heal, 0 now - without it nothing.
	Tuning.add_modifier(SOURCE, &"tier/rest_heal", Tuning.Op.SET, 20.0)
	await _take_door()
	await physics_frames(2)
	check(_director.on_stairs(), "the stairs")
	check_eq(_director.run.level, 3, "level 3")
	check(not _director.on_roof(), "not the roof")
	check_eq(_director.board_set(), &"T3_STAIRS", "tier 3's stairs' notices")
	check(_healed.has(20.0), "79.8 the stairs heal tier/rest_heal 20 (t3/stair_heal 0): %s" % [_healed])
	RunSteps.answer_finds(_director)
	_director.basement_talk().exit_asked.emit()
	await RunSteps.room_built(_director)
	check_eq(_director.run.level, 3, "tier 3")
	check_eq(_director.run.room, 1, "its room 1")
	check_eq(_director.state, RunDirector.State.FIGHT, "a fight")
	check_eq(_director.board_set(), &"T3_OFFICE", "§8яэ.1 tier 3's notices")
	return true


## §8яэ.4: tier 3's boss is the Kadrovik - his hall (t3_boss_hall), he
## at his desk in its middle, its boards BOSS3; his fall (the room cleared) leads
## up the stairs to the roof (level 4), a win of tier 3 (the cards' stage 3).
func test_tier_3_boss_is_the_kadrovik_and_leads_to_the_roof() -> bool:
	_knob(&"t2boss/brigade", 1.0)
	_knob(&"boss/intro", 1.0)
	_build(3)
	var cues: Array[StringName] = []
	_director.stage_due.connect(func(cue: STAGE_CUE) -> void: cues.append(cue.boss.id if cue.boss != null else cue.kind))
	_director.begin(7105)
	await physics_frames(3)
	check(not cues.has(TierDef.TRIO), "no Trio's entrance: %s" % [cues])
	check_eq(_director.room_type(), Tiers.BOSS, "control: its boss's room")
	check_eq(_arena.layout.id, OfficeRooms.BOSS_HALL_ID, "his hall")
	check(_arena.layout.size.x >= 24.0 and _arena.layout.size.y >= 18.0, "about 24 x 18")
	var kadr: Kadrovik = null
	for enemy in _waves.get_enemies():
		if enemy is Kadrovik:
			kadr = enemy as Kadrovik
	check(kadr != null, "the Kadrovik came")
	if kadr != null:
		var desk := _arena.to_global(Vector3(OfficeRooms.BOSS_DESK.x, 0.0, OfficeRooms.BOSS_DESK.y))
		check_near(Flat.distance(kadr.global_position, desk), 0.0, "at his desk in the middle", 0.3)
	check(tree.get_nodes_in_group(Brigade.GROUP).is_empty() and _director.host() == null, "no Brigade, no Host")
	check_eq(_director.board_set(), &"BOSS3", "his boards")
	await _clear_room()
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "won, the run goes on")
	check(_ended.is_empty(), "no run_ended")
	check_eq(MetaStore.count("wins_t3"), 1, "the win of tier 3 kept")
	check_eq(MetaStore.tier_reached(), 4, "the roof opened")
	await _take_door()
	await physics_frames(2)
	check(_director.on_stairs() and _director.on_roof(), "the roof's stairs")
	check_eq(_director.run.level, 4, "level 4")
	return true


## The door to tier 3's boss has its own sign; tier 2's the Brigade's as before.
func test_the_boss_door_sign() -> bool:
	var sign3 := _sign(3)
	check(sign3 != String(&"ROUTE_T3_BOSS"), "the strings table has ROUTE_T3_BOSS")
	check(sign3 != _sign(2), "tier 3's sign its own")
	check_eq(_sign(2), Strings.of(&"ROUTE_T2_BOSS"), "tier 2's as before")
	return true


func _sign(tier: int) -> String:
	return DOORS.boss_sign(tier)


## run/tiers 2: the Brigade leads up to the roof (level 3) as before.
func test_two_tiers_as_before() -> bool:
	_build(2, 2)
	_director.begin(7104)
	await physics_frames(3)
	await _clear_room()
	await physics_frames(2)
	await _take_door()
	await physics_frames(2)
	check(_director.on_roof(), "the roof's stairs")
	check_eq(_director.run.level, 3, "level 3 the roof")
	return true


## Tier 3's plan has the chief's room (ChiefRoom) - an elite room right before its middle rest (§8ях: the event
## room never between them, R-113); tiers 1-2 none.
func test_the_chief_s_room_in_tier_3_s_plan() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	for n in 8:
		var plan := TierPlan.build(7110 + n, 3)
		var chiefs: Array[int] = []
		for index in plan.rooms.size():
			if ChiefRoom.is_chief(plan.rooms[index]):
				chiefs.append(index)
		check_eq(chiefs.size(), 1, "seed %d: one chief's room" % (7110 + n))
		if chiefs.size() == 1:
			check_eq(plan.rooms[chiefs[0]]["type"], Tiers.ELITE, "an elite room")
			# §8ях «перед средним отдыхом» read as it stands (R-113): the room right before the middle rest - no
			# room between them, §8ш.1's event room neither.
			check_eq(plan.rooms[chiefs[0] + 1]["type"] if chiefs[0] + 1 < plan.rooms.size() else &"", Tiers.REST, "seed %d: the middle rest right after his room" % (7110 + n))
	# Control: the plans where the event stood right before the middle rest - it stands elsewhere now.
	var events := 0
	for n in 40:
		var types: Array = TierPlan.build(7110 + n, 3).rooms.map(func(room: Dictionary) -> StringName: return room["type"])
		events += 1 if types.has(Tiers.EVENT) else 0
	check_eq(events, 40, "control: tier 3's event room kept on every plan")
	for n in 8:
		for tier in [1, 2]:
			for room: Dictionary in TierPlan.build(7110 + n, tier).rooms:
				check(not ChiefRoom.is_chief(room), "tier %d: none" % tier)
	check_eq(ChiefRoom.waves(), [[{"role": Roles.CHIEF, "elite": false}]], "control: his one wave")
	return true


## The chief's room in `rooms` (ChiefRoom.is_chief), -1 none.
func _chief_of(rooms: Array[Dictionary]) -> int:
	for index in rooms.size():
		if ChiefRoom.is_chief(rooms[index]):
			return index
	return -1


## The rooms' types of `walk` (TierPlan.paths_of).
func _types_of(walk: Dictionary) -> Array[StringName]:
	var rooms: Array = walk["rooms"]
	var out: Array[StringName] = []
	out.assign(rooms.map(func(room: Dictionary) -> StringName: return room["type"]))
	return out


## §8а.3 for the chief too (S3b): his room is an elite one (§8ях), so no elite room stands right before it - the
## plan's order keeps his place for an elite (TierPlan.allowed); on every way through the tier no two elites in a row.
func test_the_chief_s_room_never_right_after_an_elite() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	var turned := 0
	for n in 40:
		var run_seed := 7110 + n
		var plan := TierPlan.build(run_seed, 3)
		var chief := _chief_of(plan.rooms)
		check(chief >= 1, "seed %d: his room after another" % run_seed)
		if chief < 1:
			continue
		var before: StringName = plan.rooms[chief - 1]["type"]
		check(before != Tiers.ELITE, "seed %d: no elite room right before his" % run_seed)
		var types: Array = plan.rooms.map(func(room: Dictionary) -> StringName: return room["type"])
		turned += 1 if types.count(Tiers.ELITE) > roundi(Tiers.knob("elites", 3)) else 0
		for walk: Dictionary in TierPlan.paths_of(run_seed, 3):
			var on_it := _types_of(walk)
			for index in range(1, on_it.size()):
				check(not (on_it[index] == Tiers.ELITE and on_it[index - 1] == Tiers.ELITE), "seed %d %s: no two elites in a row (room %d)" % [run_seed, walk["doors"], index + 1])
	check(turned > 0, "control: on some plans his room was a skirmish or a fight turned elite")
	return true


## §8ях (R-113) on every path (S3b): the stairs' skirmishes (§8б.18) never come between the chief's room and the
## middle rest - a draw of the rest's place puts them right before his room. t3/forks 2: a fork before the chief,
## his room and the rest in its stretch (the one fork of the defaults comes after the rest).
func test_the_stairs_add_no_room_between_the_chief_and_his_rest() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"t3/forks", 2.0)
	var before_him := 0
	var rng := RandomNumberGenerator.new()
	for n in 8:
		var run_seed := 7130 + n
		var plan := TierPlan.build(run_seed, 3)
		var chief := _chief_of(plan.rooms)
		var fork := -1
		for after in plan.forks():
			if plan.segment(after).has(chief):
				fork = after
		check(fork >= 0, "seed %d: his room in a fork's stretch" % run_seed)
		if fork < 0:
			continue
		for draw in 24:
			rng.seed = run_seed * 100 + draw
			var edit: Dictionary = plan.plan_fork(fork, [Tiers.STAIRS] as Array[StringName], rng)[Tiers.STAIRS]
			var next := TierPlan.new()
			next.number = 3
			next.rooms = plan.rooms.duplicate(true)
			next.apply_edit(edit)
			var at := _chief_of(next.rooms)
			check_eq(next.rooms[at + 1]["type"], Tiers.REST, "seed %d draw %d: the rest right after his room" % [run_seed, draw])
			var index: int = edit["index"]
			before_him += 1 if index == chief else 0
		for walk: Dictionary in TierPlan.paths_of(run_seed, 3):
			var on_it := _types_of(walk)
			var rest := on_it.find(Tiers.REST)
			check(rest >= 1 and on_it[rest - 1] == Tiers.ELITE, "seed %d %s: his elite room right before the rest" % [run_seed, walk["doors"]])
	check(before_him > 0, "control: some draws put the stairs' skirmishes right before his room")
	return true


## §8яэ.1: tier 3's ways' hints are its own (ROUTE_T3_*); tier 2's
## and the roof's as before. Tier 3's roles have their scenes by default.
func test_tier_3_routes_and_scenes() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	check_eq(TierPlan.route_key(&"ROUTE_VENT", 3), &"ROUTE_T3_TUBE", "«Пневмопочта»")
	check_eq(TierPlan.route_key(&"ROUTE_STAIRS_8B", 3), &"ROUTE_T3_DEPT_8B", "«Отдел»")
	check_eq(TierPlan.route_key(&"ROUTE_FLATS", 3), &"ROUTE_T3_ARCHIVE", "«Архив»")
	check_eq(TierPlan.route_key(&"ROUTE_VENT", 2), &"ROUTE_T2_CABLE", "tier 2 as before")
	for key: StringName in [&"ROUTE_T3_TUBE", &"ROUTE_T3_DEPT", &"ROUTE_T3_ARCHIVE"]:
		check(Strings.of(key) != String(key), "the strings table has %s" % key)
	for role: StringName in [Department.ROLE, Nomenklatura.ROLE_N, Roles.CHIEF, Typist.ROLE, Copier.ROLE, Courier.ROLE]:
		check(Roles.TABLE.has(role), "%s's scene by default" % role)
		if Roles.TABLE.has(role):
			check(ResourceLoader.exists(Roles.scene_of(role)), "%s's scene there" % role)
	return true


## The chief's body is wide: his room is drawn from his
## places (ChiefRoom.places: the meeting hall, else the wide ones) - never a corridor.
func test_the_chief_s_room_is_no_corridor() -> bool:
	var places := ChiefRoom.places()
	check(not places.is_empty(), "his places: %s" % [places])
	for id in places:
		check(not String(id).contains("corridor"), "no corridor: %s" % id)
	var rng := RandomNumberGenerator.new()
	for n in 12:
		rng.seed = 7190 + n
		var pick := TierPlan.pick_room(Tiers.STAIRS, {}, rng, 3, false, places)
		check(places.has(StringName(pick["template"])), "the pick one of his: %s" % pick["template"])
	return true


const STAGE_CUE := preload("res://core/stage_cue.gd")
