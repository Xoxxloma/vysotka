## Task 50 (rules §8яу.2-6, §8яу.19, §8яу.23, D-083): the overclocked implants.
## An augment comes plain or overclocked; the drum keeps the flag with its
## augment (a swap moves it, an exchange or a replacing install drops it,
## «Синтез» overclocked always, a trophy never); the chance a card comes so by
## the tier and the risk; an overclocked chamber's numbers (damage ×1.5, area
## ×1.25 - its targets to the nearest whole, one more at least - a chamber with
## no damage its time or charges ×1.5; a passive one never, §8яу.4а, task 64.5); the
## teacher's lessons on it. The loop's rig as Stage.add_drum lays it.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const OVERCLOCK := preload("res://drum/overclock.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_overclock50"

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _augments: Augments


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(OVERCLOCK.SOURCE)
	for source: StringName in [Augments.FIVE_YEAR_SOURCE, Augments.BREAK_SOURCE, Augments.NOZZLE_SOURCE]:
		Tuning.remove_modifiers(source)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99


## The hero at the origin aiming at -Z; the loop's drum (the wave in chamber 1)
## with `ids` put into chambers 2, 3 ...; in a fight, charged.
func _stage(ids: Array[StringName] = []) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/bonus_max", 0.0], [&"psychosis/gain_scale", 1.0],
			[&"psychosis/start_accumulated", 0.0], [&"drum/cooldown", 6.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	_augments = rig.augments
	var rng := RandomNumberGenerator.new()
	rng.seed = 50
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func _creep(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


## Module `id` cast now as from an overclocked chamber (`hot`) or a plain one.
func _cast(id: StringName, hot: bool) -> void:
	_controller.casting_overclocked = hot
	_effects.cast(id)
	_controller.casting_overclocked = false


func test_the_numbers_of_the_rules() -> bool:
	var rules := {
		&"overclock/damage": 1.5, &"overclock/area": 1.25, &"overclock/duration": 1.5,
		&"aug/overclock_t1": 0.2, &"aug/overclock_t2": 0.35, &"aug/overclock_risk": 0.15,
	}
	for key: StringName in rules:
		check_near(OVERCLOCK.TUNING[key], rules[key], "§8яу.3, §8яу.5 `%s`" % key, 0.0001)
	check(not OVERCLOCK.TUNING.has(&"overclock/passive"), "§8яу.4а (task 64.5): no overclock/passive - a passive one is never overclocked")
	check_eq(OVERCLOCK.targets(5, &"chain"), 6, "§8яу.3 «Разрядник» 5 -> 6")
	check_eq(OVERCLOCK.targets(4, &"chain"), 5, "4 -> 5 (×1.25)")
	check_eq(OVERCLOCK.targets(1, &"chain"), 2, "one more at least")
	check_eq(OVERCLOCK.charges(3, &"casing"), 5, "§8яу.3 «Панцирь» 3 -> 5 (half up)")
	check_near(OVERCLOCK.scale(&"overclock/damage", &"heartburst"), 1.0, "§8яу.3 «Синтез»: its numbers its own")
	check_near(OVERCLOCK.chance(1, false), 0.2, "§8яу.5 tier 1: 0.2", 0.0001)
	check_near(OVERCLOCK.chance(2, false), 0.35, "tier 2: 0.35", 0.0001)
	check_near(OVERCLOCK.chance(1, true), 0.35, "a risky choice +0.15", 0.0001)
	check_near(OVERCLOCK.chance(2, true), 0.5, "tier 2 risky: 0.5", 0.0001)
	check_near(Tuning.default_of(&"boss/hp") if Tuning.has_key(&"boss/hp") else Boss.TUNING[&"boss/hp"], 2700.0, "§8яу.11 the Three-Faced 2700")
	return true


func test_the_drum_keeps_the_flag_with_its_augment() -> bool:
	var drum := Drum.new()
	drum.setup_augments(DrumPresets.REWARDS_CHAMBERS)
	drum.install(1, &"chain", true)
	drum.install(2, &"stun")
	check(drum.is_overclocked_chamber(1) and not drum.is_overclocked_chamber(2), "§8яу.2 installed overclocked or plain")
	check(not drum.is_overclocked_chamber(0), "the start's «Импульс» plain")
	check(drum.swap_chambers(1, 2), "control: swapped")
	check(drum.is_overclocked_chamber(2) and not drum.is_overclocked_chamber(1), "a swap moves the flag with it")
	drum.install(3, &"heartburst")
	check(drum.is_overclocked(&"heartburst"), "§8яу.3 «Синтез» overclocked always")
	check(not drum.overclock(&"heartburst"), "nothing to overclock in it")
	# §8яу.5 with §8яф.2 (task 55): a trophy stands in its slot, no chamber - nothing to overclock.
	check_eq(drum.take_trophy(&"coupling"), 1, "control: a trophy in its slot")
	check(not drum.overclock(&"coupling") and not drum.is_overclocked(&"coupling"), "§8яу.5 a trophy never")
	drum.install(5, &"kinetic", true)
	check(not drum.is_overclocked_chamber(5), "§8яу.4а (task 64.5): a passive one installed plain whatever was asked")
	check(not drum.overclock(&"kinetic"), "§8яу.4а nor overclocked after")
	check_eq(drum.exchange(2, &"lunge"), &"chain", "control: the exchange gave «Разрядник» up")
	check(not drum.is_overclocked_chamber(2) and not drum.is_overclocked(&"chain"), "the one in its place plain, the flag gone")
	var rng := RandomNumberGenerator.new()
	drum.hammer = 5
	var shot := drum.fire_chamber(false, rng, 0.0, true)
	check_eq([shot["outcome"], shot["overclocked"]], [Drum.OUT_MISFIRE, false], "§8яу.4а a passive's misfire never overclocked")
	drum.install(4, &"arson", true)
	drum.hammer = 4
	shot = drum.fire_chamber(false, rng, 0.0, true)
	check_eq([shot["outcome"], shot["overclocked"]], [Drum.OUT_MODULE, true], "§8яу.4 a shot tells it overclocked")
	drum.setup_augments(DrumPresets.REWARDS_CHAMBERS)
	check(drum.module_ids().all(func(id: StringName) -> bool: return not drum.is_overclocked(id)), "a new run: none overclocked")
	return true


## §8яу.5: each card overclocked with its chance; one overclocked always never (a trophy is no card of
## these since §8яф.2: its offer is never rolled - test_trophies21); at 0 none, the draw's numbers untouched.
func test_the_cards_drawn_overclocked_by_the_chance() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5005
	var cards: Array[StringName] = [&"chain", &"lunge", &"stun"]
	var hot := 0
	for i in 4000:
		hot += OVERCLOCK.roll(cards, 0.2, rng).size()
	check_near(float(hot) / 12000.0, 0.2, "§8яу.5 a card overclocked at 0.2", 0.02)
	var never: Array[StringName] = [&"heartburst", &"white_noise"]
	var any := 0
	for i in 500:
		any += OVERCLOCK.roll(never, 1.0, rng).size()
	check_eq(any, 0, "§8яу.3 «Синтез» and «Белый шум» (overclocked always) never")
	# §8яу.4а (task 64.5): a passive card never, its roll made all the same (the seed's cards kept).
	var passives: Array[StringName] = ModuleDb.passive_ids()
	var with_roll := RandomNumberGenerator.new()
	with_roll.seed = 64
	check(OVERCLOCK.roll(passives, 1.0, with_roll).is_empty(), "§8яу.4а a passive card never overclocked: %s" % [passives])
	var plain := RandomNumberGenerator.new()
	plain.seed = 64
	for id in passives:
		plain.randf()
	check_eq(with_roll.randf(), plain.randf(), "§8яу.4а a roll a card still: the draw after it the same")
	var drum := Drum.new()
	drum.setup_augments(DrumPresets.REWARDS_CHAMBERS)
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 77
	b.seed = 77
	var none: Array[StringName] = []
	check_eq(Augments.draw_offer(drum, a, 3, [], &"", 1, 0.0, none), Augments.draw_offer(drum, b), "at 0 the draw as before")
	check(none.is_empty(), "at 0 none overclocked")
	var all: Array[StringName] = []
	var offer := Augments.draw_offer(drum, a, 3, [], &"", 1, 1.0, all)
	check_eq(all.size(), offer.filter(func(id: StringName) -> bool: return not ModuleDb.always_overclocked(id) and not ModuleDb.is_passive(id)).size(), "at 1 every firing card overclocked: %s / %s" % [all, offer])
	check(all.all(func(id: StringName) -> bool: return not ModuleDb.is_passive(id)), "§8яу.4а no passive card among them: %s" % [all])
	return true


## §8яу.3: «Разрядник» overclocked - 6 targets, 37.5 each (25 ×1.5).
func test_an_overclocked_chain() -> bool:
	_stage()
	var enemies: Array[Enemy] = []
	for i in 7:
		enemies.append(_creep(Vector3(0.0, 0.0, -7.5 - 5.5 * i)))
	await physics_frames(2)
	_cast(&"chain", false)
	check_eq(enemies.filter(func(enemy: Enemy) -> bool: return enemy.health.hp < enemy.health.max_hp).size(), 5, "control: plain, five")
	for enemy in enemies:
		enemy.health.reset()
	_cast(&"chain", true)
	var struck := enemies.filter(func(enemy: Enemy) -> bool: return enemy.health.hp < enemy.health.max_hp)
	check_eq(struck.size(), 6, "§8яу.3 overclocked: six")
	check_near(enemies[0].health.max_hp - enemies[0].health.hp, 37.5, "§8яу.3 25 ×1.5", 0.01)
	return true


## §8яу.3: a chamber with no damage - «Панцирь» 3 -> 5 charges, «Манекен» 4 -> 6 s,
## «Четвёртое измерение» 2 -> 3 s (task 67.3б: its level 1 2 s); the knobs as they were after.
func test_overclocked_chambers_with_no_damage() -> bool:
	_stage()
	_cast(&"casing", true)
	check_eq(_player.get_casing(), 5, "§8яу.3 «Панцирь» overclocked: 5")
	_cast(&"casing", false)
	check_eq(_player.get_casing(), 3, "control: plain 3")
	_cast(&"decoy", true)
	var decoys: Array[Node] = tree.get_nodes_in_group(Decoy.GROUP)
	check(not decoys.is_empty(), "control: the projection")
	if not decoys.is_empty():
		check_near(float(decoys.back().get(&"_left")), 6.0, "§8яу.3 «Манекен» 4 ×1.5: 6 s", 0.05)
	check_near(Tuning.f(&"decoy/sec", 4.0), 4.0, "the knob as it was after", 0.0001)
	_cast(&"slowtime", true)
	check_near(WorldTime.left(), 1.5, "§8яу.3 «Четвёртое измерение» 1 (level 1, 70.2) ×1.5: 1.5 s", 0.05)
	check_near(Tuning.f(&"slowtime/sec", 1.0), 1.0, "the knob as it was after", 0.0001)
	WorldTime.end()
	return true


## §8яу.3: «Помеха» overclocked - 15 (10 ×1.5) and its cone 8.75 m (7 ×1.25).
func test_an_overclocked_stun() -> bool:
	_stage()
	var near := _creep(Vector3(0.0, 0.0, -3.0))
	var far := _creep(Vector3(0.0, 0.0, -8.0))
	await physics_frames(2)
	_cast(&"stun", false)
	check(not far.is_stunned(), "control: plain, 8 m off - out of its 7")
	near.health.reset()
	_cast(&"stun", true)
	check(far.is_stunned(), "§8яу.3 area ×1.25: 8 m in")
	check_near(near.health.max_hp - near.health.hp, 15.0, "§8яу.3 damage ×1.5: 15", 0.01)
	return true


## §8яу.4а (task 64.5, the author; was §8яу.3's ×1.5): a passive one is never
## overclocked - asked to, it stays plain and its numbers its own: «Пятилетка» +10 %
## a shot, «Кинетик» 10, «Заслон» one blow a shot of F (task 67.2, no wheel).
func test_passives_stay_plain() -> bool:
	_stage([&"five_year", &"kinetic", &"screen"])
	var scale := Tuning.f(Augments.FISTS_DAMAGE, 1.0)
	for id: StringName in [&"five_year", &"kinetic", &"screen"]:
		check(not _controller.drum.overclock(id) and not _controller.drum.is_overclocked(id), "§8яу.4а «%s» not overclocked" % id)
	_controller.module_cast.emit(&"wave")
	check_near(Tuning.f(Augments.FISTS_DAMAGE, 1.0), scale * 1.1, "«Пятилетка» +10 %", 0.0001)
	var near := _creep(Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	Events.player_dashed.emit()
	check_near(near.health.max_hp - near.health.hp, 10.0, "«Кинетик» 10", 0.01)
	Events.drum_fired.emit({"outcome": Drum.OUT_MISFIRE, "via": DrumController.VIA_F})
	var health := _player.get_node(^"Health") as Health
	var hp := health.hp
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 0.0))
	await physics_frames(2)
	check_near(health.hp, hp, "«Заслон» takes the blow after F's shot")
	await seconds(0.7)
	check(not _player.has_screen(), "one a shot (level 1), not armed again")
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 0.0))
	check(health.hp < hp, "the second blow lands")
	return true


## §8яу.23 (task 50): «Выстрели перепрошитой каморой» - an overclocked shot (a plain
## one nothing); «Конспект» slows those within 5 m; «Поставь перепрошитый модуль» -
## an augment taken overclocked; «Зачисти три комнаты подряд на психозе 60+» (§8яу.41).
func test_the_teacher_s_lessons() -> bool:
	_stage([&"chain"])
	MetaStore.set_steps(&"notebook", 2)
	var director := RunDirector.new()
	director.run = RunState.new()
	director.run.upgrades[TeacherTasks.KONSPEKT] = 1
	var teacher := TeacherTasks.new()
	add_node(teacher)
	teacher.setup(director, _player)
	teacher.bind_drum(_controller)
	teacher.set(&"_active", [TeacherTasks.LESSON_CURSED, TeacherTasks.LESSON_PSY40, TeacherTasks.TEST_BOSS70] as Array[StringName])
	check_eq(TeacherTasks.task(TeacherTasks.LESSON_CURSED)["text"], "Выстрели перепрошитой каморой", "§8яу.23 the lesson's words")
	check_eq(TeacherTasks.task(TeacherTasks.LESSON_PSY40)["text"], "Поставь перепрошитый модуль", "§8яу.23 the second's")
	check_eq(TeacherTasks.task(TeacherTasks.TEST_BOSS70)["text"], "Зачисти три комнаты подряд на психозе 60+", "§8яу.41 the test's (was 70+)")
	var near := _creep(Vector3(0.0, 0.0, -4.5))
	var far := _creep(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_controller.drum.hammer = 1
	_controller.loop_shot()
	check(not MetaStore.tasks_done().has(TeacherTasks.LESSON_CURSED), "§8яу.23 a plain shot: not the lesson")
	_controller.drum.overclock(&"chain")
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.drum.hammer = 1
	_controller.loop_shot()
	check(MetaStore.tasks_done().has(TeacherTasks.LESSON_CURSED), "§8яу.23 an overclocked shot: the lesson done")
	check(near.is_slowed() and not far.is_slowed(), "§8яу.23 «Конспект»: within 5 m slowed, 6 m off not")
	director.augment_taken.emit(&"chain", [] as Array[StringName], 2, &"")
	check(MetaStore.tasks_done().has(TeacherTasks.LESSON_PSY40), "§8яу.23 an overclocked augment taken: done")
	Events.tier_room_started.emit({"fight": true, "type": TierPlan.FIGHT})
	_controller.set_psychosis_total(65.0)
	for room in 2:
		Events.room_cleared.emit()
		Events.tier_room_started.emit({"fight": true, "type": TierPlan.FIGHT})
	check(not MetaStore.tasks_done().has(TeacherTasks.TEST_BOSS70), "two rooms at 60+: not yet")
	_controller.set_psychosis_total(55.0)
	Events.room_cleared.emit()
	_controller.set_psychosis_total(80.0)
	for room in 2:
		Events.tier_room_started.emit({"fight": true, "type": TierPlan.FIGHT})
		Events.room_cleared.emit()
	check(not MetaStore.tasks_done().has(TeacherTasks.TEST_BOSS70), "one under 60 between: counted anew")
	Events.tier_room_started.emit({"fight": true, "type": TierPlan.FIGHT})
	Events.room_cleared.emit()
	check(MetaStore.tasks_done().has(TeacherTasks.TEST_BOSS70), "§8яу.41 three rooms in a row at 60+: done")
	director.free()
	return true
