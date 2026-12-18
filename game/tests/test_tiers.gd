## Rules §8с (task 21, idea 3, D-060; the critic's §8с.12): a run through two
## tiers. Tier 2's plan (8-9 rooms, 1 fork, its paths' places and hints); the
## first win over the Trio ends the run as before (it opens tier 2), a later one
## opens her room's doors - the stairs (room 0 of tier 2, a rest healing
## t2/stair_heal, the loop's psychosis -½, kept from her fall), E at its way up
## to tier 2's room 1; tier 2's numbers (t2/*) on tier 2 only, never under
## run/structure 0; its boss's stand-in a horde with the brigadier in wave 3,
## won when all are down; the summary «Ярус 2 · Цеха», its rooms the run's; the
## record's tier per room, per tier time, the tier of a death. run/tiers 1: the
## run ends with her whatever is open.
extends TestCase

const SOURCE := &"test_tiers"
const MAIN_SCENE := preload("res://main.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const C := &"creep"
const B := &"brute"
const S := &"support"
const T := &"shooter"

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _rooms: Array[Dictionary] = []
var _ended: Array[Dictionary] = []
var _healed: Array[float] = []
var _scene: Node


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
	# The real scene first, at once (game-developer2's catch): alive, its overlay
	# takes the preset's change back (drum/preset) for a session switch and asks
	# the gone scene for a restart.
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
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


## A director with stub enemies (as test_tier_run's), `tiers` tiers, tier 2
## open or not.
func _build(tiers: int = 2, open: bool = true, structure: int = 1) -> void:
	_knob(&"run/structure", float(structure))
	_knob(&"run/tiers", float(tiers))
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	if open:
		MetaPerks.open_tier(2)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		C: StubEnemy.make_scene(C, "Крип"),
		B: StubEnemy.make_scene(B, "Громила"),
		S: StubEnemy.make_scene(S, "Поддержка"),
		T: StubEnemy.make_scene(T, "Стрелок"),
		LevelTable.JUMPER: StubEnemy.make_scene(LevelTable.JUMPER, "Прыгун"),
		LevelTable.KAMIKAZE: StubEnemy.make_scene(LevelTable.KAMIKAZE, "Камикадзе"),
		# §8яв.2 (task 24): tier 2's workers in its waves - stubs too.
		Tiers.LOADER: StubEnemy.make_scene(Tiers.LOADER, "Погрузчик"),
		Tiers.WELDER: StubEnemy.make_scene(Tiers.WELDER, "Сварщик"),
		Tiers.INSPECTOR: StubEnemy.make_scene(Tiers.INSPECTOR, "Контролёр ОТК"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(_arena, _player, _waves, scenes)
	_rooms = []
	_ended = []
	_healed = []
	_director.room_started.connect(func(info: Dictionary) -> void: _rooms.append(info))
	_director.run_ended.connect(func(summary: Dictionary) -> void: _ended.append(summary))
	if not Events.player_healed.is_connected(_on_healed):
		Events.player_healed.connect(_on_healed)


func _on_healed(amount: float) -> void:
	_healed.append(amount)


func _kill_wave() -> void:
	for enemy in _waves.get_enemies():
		(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))


func _clear_room() -> void:
	for step in 1200:
		if _director.state != RunDirector.State.FIGHT:
			return
		_kill_wave()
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


## The Trio's room of tier 1 (run/start_at_boss), her fall.
func _win_the_trio(seed: int) -> void:
	_knob(&"run/start_at_boss", 1.0)
	_director.begin(seed)
	await physics_frames(3)
	check_eq(_director.room_type(), TierPlan.BOSS, "control: her room")
	Events.boss_fell.emit(null)
	await physics_frames(1)


# --- the plan ----------------------------------------------------------------

func test_tier_two_is_eight_or_nine_rooms_and_one_fork() -> bool:
	for seed in range(1, 21):
		var plan := TierPlan.build(seed, 2)
		check_eq(plan.number, 2, "seed %d: the plan's tier" % seed)
		check(plan.size() >= 8 and plan.size() <= 9, "§8с.12 8-9 rooms: seed %d has %d" % [seed, plan.size()])
		check_eq(plan.forks().size(), 1, "§8с.12 one fork, seed %d" % seed)
		check_eq(plan.type_of(plan.size()), TierPlan.BOSS, "the boss last")
		check_eq(plan.type_of(plan.size() - 1), TierPlan.REST_BOSS, "the rest before the boss")
		var rests := 0
		for room in plan.rooms:
			if room["type"] == TierPlan.REST:
				rests += 1
		check_eq(rests, 1, "a rest in the middle")
		check(plan.estimate_sec() <= 12.0 * 60.0, "§8с.12 ≤ 12 minutes of fighting: %.0f s" % plan.estimate_sec())
		# Tier 1 as before.
		var one := TierPlan.build(seed)
		check_eq(one.number, 1, "tier 1's plan")
		check_eq(one.forks().size(), 3, "tier 1: its 3 forks")
	return true


func test_tier_two_paths_have_their_places_and_hints() -> bool:
	for path: StringName in TierPlan.PATHS:
		var places := TierPlan.pool(path, 2)
		check_eq(places, RoomTemplates.tier_pool(path, 2), "%s: tier 2's places" % path)
		check(not places.is_empty(), "%s: tier 2 has places" % path)
		check_eq(TierPlan.pool(path), RoomTemplates.tier_pool(path), "%s: tier 1's as before" % path)
	check_eq(TierPlan.hint_of(TierPlan.STAIRS, 2), Strings.of(&"ROUTE_T2_WORKSHOP"), "§8с.3 the workshop")
	check_eq(TierPlan.hint_of(TierPlan.VENT, 2), Strings.of(&"ROUTE_T2_CABLE"), "§8с.3 the cable tunnel")
	check_eq(TierPlan.hint_of(TierPlan.FLATS, 2), Strings.of(&"ROUTE_T2_STORE"), "§8с.3 the store")
	check_eq(TierPlan.hint_of(TierPlan.FLATS), Strings.of(&"ROUTE_FLATS"), "tier 1's hint as before")
	check_eq(TierPlan.hint_8b({"path": TierPlan.FLATS, "edit": TierPlan.EDIT_ELITE, "augment": true}, 2), Strings.of(&"ROUTE_T2_STORE_AUGMENT"), "§8б's hint on tier 2")
	check_eq(TierPlan.hint_8b({"path": TierPlan.VENT, "edit": TierPlan.EDIT_NONE}, 2), Strings.of(&"ROUTE_T2_CABLE_NOTHING"), "§8б's hint on tier 2")
	for key: StringName in [&"ROUTE_T2_WORKSHOP_8B", &"ROUTE_T2_CABLE_8B", &"ROUTE_T2_STORE_UPGRADE", &"ROUTE_T2_STORE_NOTHING", &"ROUTE_T2_BOSS", &"TIER_NAME_2"]:
		check(Strings.of(key) != String(key), "the strings table has %s" % key)
	check_eq(Tiers.record_path(TierPlan.STAIRS, 2), "workshop", "§8с.9 the record's names")
	check_eq(Tiers.record_path(TierPlan.VENT, 2), "cable", "§8с.9")
	check_eq(Tiers.record_path(TierPlan.FLATS, 2), "store", "§8с.9")
	check_eq(Tiers.record_path(TierPlan.FLATS, 1), "flats", "tier 1's as before")
	return true


# --- the run's end and the stairs --------------------------------------------

## Rules §8яг.2 (225a740, f56600d): every tier open from the first run - the
## Trio's first win leads on to the stairs; the shelter's «доступно: ярус 2» by
## the first arrival.
func test_the_first_win_over_the_trio_leads_on_to_tier_two() -> bool:
	_build(2, false)
	check_eq(MetaStore.tier_reached(), 1, "control: a new game")
	check_eq(_director.last_tier(), Tiers.levels(), "§8яг.2 every level open from the first run")
	await _win_the_trio(2101)
	check(_director.state != RunDirector.State.VICTORY, "§8яг.2 the first win: the run goes on")
	check_eq(_ended.size(), 0, "no run_ended")
	check_eq(MetaStore.tier_reached(), 2, "§8яг.2 tier 2 open in the shelter")
	return true


func test_run_tiers_one_ends_with_her_whatever_is_open() -> bool:
	_build(1, true)
	await _win_the_trio(2102)
	check_eq(_director.state, RunDirector.State.VICTORY, "run/tiers 1: as before §8с")
	check_eq(_ended.size(), 1, "run_ended")
	return true


func test_a_later_win_goes_up_the_stairs_to_tier_two() -> bool:
	_build(2, true)
	await _win_the_trio(2103)
	check_eq(_director.state, RunDirector.State.CLEARED, "§8с.1 her fall is no end: the room cleared")
	check(_ended.is_empty(), "no run_ended")
	check_eq(_director.run.level, 1, "still tier 1")
	var trio_rooms := _director.run.tier.size()
	_player.health.apply_hit(HitInfo.make(80.0, HitInfo.KIND_MELEE))
	_healed.clear()
	# Task 79.8: the stairs heal tier/rest_heal (the doctor's «Отдых», here 20) on top of
	# their own t2/stair_heal, 0 now - without it nothing.
	Tuning.add_modifier(SOURCE, &"tier/rest_heal", Tuning.Op.SET, 20.0)
	var before := _rooms.size()
	await _take_door()
	await physics_frames(2)
	check(_director.on_stairs(), "§8с.2 out of her room: the stairs")
	check_eq(_director.room_type(), Tiers.STAIRWAY, "the stairs' type")
	check_eq(_director.run.level, 2, "tier 2")
	check_eq(_director.run.room, 0, "room 0 of tier 2")
	check_eq(_director.state, RunDirector.State.CLEARED, "no fight")
	check_eq(_director.run.tier.number, 2, "tier 2's plan")
	check(_director.is_rest_room(), "§8с.2 a rest as the middle one")
	check_eq(_rooms.size(), before + 1, "room_started for the stairs")
	if _rooms.size() > before:
		check_eq(_rooms[-1].get("type"), Tiers.STAIRWAY, "its info's type")
		check_eq(int(_rooms[-1].get("level", 0)), 2, "its info's tier")
		check_eq(String(_rooms[-1].get("template", "")), String(RoomTemplates.STAIRWAY), "the stairs' place")
	check(_healed.has(20.0), "79.8 the stairs heal tier/rest_heal 20 (t2/stair_heal 0): %s" % [_healed])
	check(_director.basement_exit() != null, "the way up by E")
	for door in _arena.get_doors():
		check(not door.is_open(), "the way up shut: E only")
	# E at it: tier 2's room 1.
	_director.basement_talk().exit_asked.emit()
	await physics_frames(4)
	check(not _director.on_stairs(), "off the stairs")
	check_eq(_director.run.level, 2, "tier 2")
	check_eq(_director.run.room, 1, "its room 1")
	check(TierPlan.FIGHTING.has(_director.room_type()), "a fighting room: %s" % _director.room_type())
	var info := _director.room_info()
	check_eq(int(info.get("level", 0)), 2, "room_info's tier")
	check_eq(int(info.get("rooms", 0)), _director.run.tier.size(), "of tier 2's rooms")
	check(RoomTemplates.tier_pool(StringName(info.get("place_path", &"")), 2).has(StringName(info.get("template", &""))), "a place of tier 2's pool: %s" % info.get("template"))
	# The summary counts the whole run's rooms (§8с.8): quit now.
	check(_director.quit_run(), "quit mid-run")
	check_eq(int(_director.summary().get("rooms_done", -1)), trio_rooms, "tier 1's rooms counted, none of tier 2's done yet")
	check_eq(int(_director.summary().get("tier", 0)), 2, "the summary's tier")
	check_eq(String(_director.summary().get("tier_name", "")), Strings.of(&"TIER_NAME_2"), "«Цеха»")
	return true


## QA's soak of 55bd096 (step 3): her whistle's creeps are no wave's - left
## alive after her fall they pinned the hero by the door to the stairs.
func test_her_own_creeps_go_with_her_when_the_run_goes_on() -> bool:
	_build(2, true)
	_knob(&"run/start_at_boss", 1.0)
	_director.begin(2109)
	await physics_frames(3)
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(_player, _arena.nav)
	creep.position = Vector3(2.0, 0.0, 2.0)
	_waves.add_child(creep)
	await physics_frames(2)
	check(not _waves.get_enemies().has(creep), "control: hers, no wave's")
	Events.boss_fell.emit(null)
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.CLEARED, "control: the run goes on")
	check(not is_instance_valid(creep), "her creep gone with her")
	return true


func test_tier_two_boss_stand_in_is_a_horde_with_the_brigadier_in_wave_three() -> bool:
	_build(2, true)
	_knob(&"run/start_tier", 2.0)
	_knob(&"run/start_at_boss", 1.0)
	_director.begin(2104)
	await physics_frames(3)
	check_eq(_director.run.level, 2, "run/start_tier 2")
	check_eq(_director.room_type(), TierPlan.BOSS, "its boss's room")
	check_eq(String(_director.room_info().get("template", "")), String(RoomTemplates.TIER2_BOSS), "§8с.1 the stand-in's room")
	var waves: Array = _director.get(&"_room_waves")
	check_eq(waves.size(), 4, "a horde's four waves")
	for index in waves.size():
		var elites := (waves[index] as Array).filter(func(enemy: Dictionary) -> bool: return enemy.get("elite", false))
		if index == RunDirector.BRIGADIER_WAVE:
			check_eq(elites.size(), 1, "§8с.12 the brigadier in wave 3")
			if not elites.is_empty():
				# §8яв.2 (task 24): no tier 1's enemy on tier 2 - the brute's place the loader's.
				check_eq(elites[0]["role"], Tiers.LOADER, "an elite loader (the brute's place on tier 2)")
		else:
			check(elites.is_empty(), "wave %d: no elite" % (index + 1))
	await _clear_room()
	check_eq(_director.state, RunDirector.State.VICTORY, "§8с.12 won when all are down")
	check_eq(_ended.size(), 1, "run_ended")
	if not _ended.is_empty():
		check_eq(int(_ended[0].get("tier", 0)), 2, "on tier 2")
		check(bool(_ended[0].get("victory", false)), "a victory")
	return true


# --- tier 2's numbers --------------------------------------------------------

func test_tier_two_numbers_only_on_tier_two() -> bool:
	var creep_hp := Tuning.f(&"creep/hp", Creep.TUNING[&"creep/hp"])
	var brute_hp := Tuning.f(&"brute/hp", Brute.TUNING[&"brute/hp"])
	var damage := Tuning.f(&"creep/damage", Creep.TUNING[&"creep/damage"])
	var bottle := Tuning.f(&"shooter/bottle_damage", Shooter.TUNING[&"shooter/bottle_damage"])
	_build(2, true)
	_director.begin(2105)
	await physics_frames(2)
	check_near(Tuning.f(&"creep/hp", 0.0), creep_hp, "tier 1: the creep's health as it is")
	_knob(&"run/start_tier", 2.0)
	_director.begin(2106)
	await physics_frames(2)
	check_eq(_director.run.level, 2, "control: tier 2")
	check_near(Tuning.f(&"creep/hp", 0.0), creep_hp * 1.15, "§8с.12 the creep x1.15")
	check_near(Tuning.f(&"brute/hp", 0.0), brute_hp * 1.3, "§8с.12 the others x1.3")
	check_near(Tuning.f(&"creep/damage", 0.0), damage * 1.2, "§8с.6 damage x1.2")
	check_near(Tuning.f(&"shooter/bottle_damage", 0.0), bottle * 1.2, "every damage of theirs")
	check_near(_director.tier_scrap(10.0), 15.0, "§8с.6 scrap x1.5")
	check(not Tiers.enemy_keys().has(&"t2/press_damage"), "§8с.12 the press's 40 not scaled")
	_knob(&"run/start_tier", 1.0)
	_director.begin(2107)
	await physics_frames(2)
	check_near(Tuning.f(&"creep/hp", 0.0), creep_hp, "a new run on tier 1: as it is")
	check_near(_director.tier_scrap(10.0), 10.0, "tier 1's scrap as it is")
	return true


func test_structure_zero_level_two_is_no_tier_two() -> bool:
	var creep_hp := Tuning.f(&"creep/hp", Creep.TUNING[&"creep/hp"])
	_build(2, true, 0)
	_knob(&"run/start_tier", 2.0)
	_director.begin(2108, 2)
	await physics_frames(2)
	check(_director.run.tier == null, "control: run/structure 0")
	check_eq(_director.run.level, 2, "control: its level 2")
	check_eq(_director.tier_number(), 0, "no tier")
	check_near(Tuning.f(&"creep/hp", 0.0), creep_hp, "§8с.6 no t2 numbers")
	check(not _director.room_info().has("type"), "no tier's room")
	return true


# --- the summary and the interface -------------------------------------------

func test_the_summary_line_names_tier_two() -> bool:
	var line := SummaryPlate.line_of({"level": 2, "tier": 2, "tier_name": "Цеха", "rooms_done": 17, "scrap": 40, "psychosis": 12.0})
	check_eq(line, "Ярус 2 · Цеха · комнат 17 · лом +40 · психоз 12", "§8с.8")
	var old := SummaryPlate.line_of({"level": 1, "tier": 1, "tier_name": "", "rooms_done": 4, "scrap": 5, "psychosis": 3.0})
	check_eq(old, "Ярус 1 · комнат 4 · лом +5 · психоз 3", "tier 1 as before")
	var hud := GameHud.new()
	add_node(hud)
	await frames(1)
	hud.set_room(2, 3, 9, false, "Цеха")
	check(hud.get_room_text().begins_with("Ярус 2 · Цеха · комната 3/9"), "§8с.8 the HUD: %s" % hud.get_room_text())
	hud.set_room(1, 3, 11)
	check(hud.get_room_text().begins_with("Ярус 1 · комната 3/11"), "tier 1 as before: %s" % hud.get_room_text())
	return true


## The real scene: run/start_tier 2 - the stairs' line on the HUD, E at the
## way up (the hero walked to it) to room 1 «Ярус 2 · Цеха · комната 1/N»; the
## psychosis of the Trio's fall kept and halved by the stairs.
func test_the_real_scene_goes_up_the_stairs_by_e() -> bool:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/start_tier", 2.0)
	MetaPerks.open_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2109)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var overlay: RunOverlay = _scene.get(&"overlay")
	check(director.on_stairs(), "§8с.1 run/start_tier 2: the stairs")
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · Цеха · лестница", "§8с.8 the stairs' line")
	var way := director.basement_exit()
	check(way != null, "the way up")
	if way == null:
		return true
	var player: Node3D = _scene.get(&"player")
	player.call(&"teleport", way.exit_from())
	await physics_frames(3)
	check(way.is_hint_visible(), "«E — выйти» by it")
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(4)
	check_eq(director.run.room, 1, "§8с.2 E: tier 2's room 1")
	check(overlay.hud.get_room_text().begins_with("Ярус 2 · Цеха · комната 1/%d" % director.run.tier.size()), "the HUD: %s" % overlay.hud.get_room_text())
	return true


func test_the_trio_fall_keeps_the_psychosis_when_the_run_goes_on() -> bool:
	# The loop's psychosis whatever preset a test before left (game-developer2's catch).
	_knob(&"drum/preset", float(DrumPresets.LOOP))
	# Rules §8яа (task 22): the old rules of §8с.7 here; with the floor every boss
	# takes psychosis to the floor (test_psychosis_floor).
	_knob(&"psychosis/floor_mode", 0.0)
	_knob(&"run/tiers", 2.0)
	_knob(&"run/start_at_boss", 1.0)
	MetaPerks.open_tier(2)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2110)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var drum: DrumController = _scene.get(&"drum")
	check(drum.is_loop(), "control: the loop's psychosis")
	drum.add_psychosis(40.0, false)
	var held := drum.psychosis_accumulated()
	check(held > 30.0, "control: psychosis accumulated %.1f" % held)
	Events.boss_fell.emit(null)
	await physics_frames(2)
	check_eq(director.state, RunDirector.State.CLEARED, "the run goes on")
	check_near(drum.psychosis_accumulated(), held, "§8с.7 (R-51 at the last boss only): kept")
	for door in (_scene.get(&"arena") as Arena).get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			break
	await physics_frames(4)
	check(director.on_stairs(), "the stairs")
	var share := PsychosisLoop.tuned(&"psychosis/rest_share")
	check_near(drum.psychosis_accumulated(), held * (1.0 - share), "§8с.2 the stairs take the middle rest's share")
	return true


# --- the record -----------------------------------------------------------------

func test_the_record_says_the_tier() -> bool:
	_build(2, true)
	var log := RunLog.new()
	add_node(log)
	log.setup(_director, null, _player, _waves)
	await _win_the_trio(2111)
	await _take_door()
	_director.basement_talk().exit_asked.emit()
	await physics_frames(4)
	_player.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
	Events.player_died.emit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	var record := log.snapshot()
	var rooms: Array = record.get("rooms", [])
	check(rooms.size() >= 3, "her room, the stairs, tier 2's room 1: %d" % rooms.size())
	if rooms.size() >= 3:
		check_eq(int(rooms[0].get("tier", 0)), 1, "§8с.9 her room's tier")
		check_eq(int(rooms[-2].get("tier", 0)), 2, "the stairs' tier")
		check_eq(int(rooms[-1].get("tier", 0)), 2, "tier 2's room")
		check(["workshop", "cable", "store"].has(String(rooms[-1].get("path", ""))), "§8с.9 tier 2's path's name: %s" % rooms[-1].get("path"))
	var result: Dictionary = record.get("result", {})
	check_eq(int(result.get("tier", 0)), 2, "§8с.9 the tier it ended on")
	var tier_sec: Dictionary = result.get("tier_sec", {})
	check(tier_sec.has("1") and tier_sec.has("2"), "§8с.9 each tier's time: %s" % [tier_sec])
	var deaths := (record.get("events", []) as Array).filter(func(event: Dictionary) -> bool: return event.get("type", "") == "death")
	check(not deaths.is_empty() and int(deaths[-1].get("tier", 0)) == 2, "§8с.9 the tier of the death")
	return true
