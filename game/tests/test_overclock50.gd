## §8яу.2-6, §8яу.19, §8яу.23 overclocked implants: the drum keeps the flag with its augment (a swap moves it, an
## exchange or replacing install drops it, «Синтез» always, a trophy never); the chance by tier and risk; damage
## x1.5, area x1.25, no-damage chambers' time or charges x1.5, a passive never (§8яу.4а); the teacher's lessons.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Contracts := preload("res://tests/stubs/contracts.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const OVERCLOCK := preload("res://drum/overclock.gd")
const TEACHER_RUN := preload("res://run/teacher_run.gd")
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
	for source: StringName in [Augments.BREAK_SOURCE, Augments.NOZZLE_SOURCE]:
		Tuning.remove_modifiers(source)


## The hero at the origin aiming at -Z; the loop's drum (the wave in chamber 1)
## with `ids` put into chambers 2, 3 ...; in a fight, charged.
func _stage(ids: Array[StringName] = []) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	for row: Array in [[&"psychosis/gain_scale", 1.0],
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
	}
	for key: StringName in rules:
		check_near(OVERCLOCK.TUNING[key], rules[key], "§8яу.3 `%s`" % key, 0.0001)
	check(not OVERCLOCK.TUNING.has(&"overclock/passive"), "§8яу.4а (task 64.5): no overclock/passive - a passive one is never overclocked")
	check_eq(OVERCLOCK.targets(5, &"chain"), 6, "§8яу.3 «Разрядник» 5 -> 6")
	check_eq(OVERCLOCK.targets(4, &"chain"), 5, "4 -> 5 (×1.25)")
	check_eq(OVERCLOCK.targets(1, &"chain"), 2, "one more at least")
	check_eq(OVERCLOCK.charges(3, &"casing"), 5, "§8яу.3 «Панцирь» 3 -> 5 (half up)")
	check_near(OVERCLOCK.scale(&"overclock/damage", &"heartburst"), 1.0, "§8яу.3 «Синтез»: its numbers its own")
	check_near(Tuning.default_of(&"boss/hp") if Tuning.has_key(&"boss/hp") else Boss.TUNING[&"boss/hp"], 2700.0, "§8яу.11 the Three-Faced 2700")
	return true


func test_the_drum_keeps_the_flag_with_its_augment() -> bool:
	var drum := Drum.new()
	drum.setup_augments()
	drum.install(1, &"chain")
	drum.overclock(&"chain")
	drum.install(2, &"stun")
	check(drum.is_overclocked_chamber(1) and not drum.is_overclocked_chamber(2), "§8яу.2 installed overclocked or plain")
	check(not drum.is_overclocked_chamber(Drum.OWN), "the start's «Импульс» plain")
	check(drum.swap_chambers(1, 2), "control: swapped")
	check(drum.is_overclocked_chamber(2) and not drum.is_overclocked_chamber(1), "a swap moves the flag with it")
	drum.install(3, &"heartburst")
	check(drum.is_overclocked(&"heartburst"), "§8яу.3 «Синтез» overclocked always")
	check(not drum.overclock(&"heartburst"), "nothing to overclock in it")
	# §8яу.5 with §8яф.2: a trophy stands in its slot, no chamber - nothing to overclock.
	check_eq(drum.take_trophy(&"coupling"), 1, "control: a trophy in its slot")
	check(not drum.overclock(&"coupling") and not drum.is_overclocked(&"coupling"), "§8яу.5 a trophy never")
	drum.install(5, &"nozzle")
	drum.overclock(&"nozzle")
	check(not drum.is_overclocked_chamber(5), "§8яу.4а (task 64.5): a passive one stays plain")
	check(not drum.overclock(&"nozzle"), "§8яу.4а nor overclocked after")
	check_eq(drum.exchange(2, &"lunge"), &"chain", "control: the exchange gave «Разрядник» up")
	check(not drum.is_overclocked_chamber(2) and not drum.is_overclocked(&"chain"), "the one in its place plain, the flag gone")
	var rng := RandomNumberGenerator.new()
	drum.hammer = 5
	var shot := drum.fire_chamber(rng)
	check_eq([shot.outcome, shot.overclocked], [Drum.OUT_MISFIRE, false], "§8яу.4а a passive's misfire never overclocked")
	drum.install(4, &"arson")
	drum.overclock(&"arson")
	drum.hammer = 4
	shot = drum.fire_chamber(rng)
	check_eq([shot.outcome, shot.overclocked], [Drum.OUT_MODULE, true], "§8яу.4 a shot tells it overclocked")
	drum.setup_augments()
	check(drum.module_ids().all(func(id: StringName) -> bool: return not drum.is_overclocked(id)), "a new run: none overclocked")
	return true


## §8яу.3: «Разрядник» overclocked - 6 targets, 34.5 each (23 ×1.5).
func test_an_overclocked_chain() -> bool:
	_stage()
	var enemies: Array[Enemy] = []
	for i in 7:
		enemies.append(_creep(Vector3(0.0, 0.0, -2.5 - 1.1 * i)))
	await physics_frames(2)
	_cast(&"chain", false)
	check_eq(enemies.filter(func(enemy: Enemy) -> bool: return enemy.health.hp < enemy.health.max_hp).size(), 5, "control: plain, five")
	for enemy in enemies:
		enemy.health.reset()
	_cast(&"chain", true)
	var struck := enemies.filter(func(enemy: Enemy) -> bool: return enemy.health.hp < enemy.health.max_hp)
	check_eq(struck.size(), 6, "§8яу.3 overclocked: six")
	check_near(enemies[0].health.max_hp - enemies[0].health.hp, 34.5, "§8яу.3 23 ×1.5", 0.01)
	return true


## §8яу.3: a chamber with no damage - «Панцирь» 2 -> 3 charges, «Манекен» 4 -> 6 s,
## «Четвёртое измерение» 2 -> 3 s; the knobs as they were after.
func test_overclocked_chambers_with_no_damage() -> bool:
	_stage()
	_cast(&"casing", true)
	check_eq(_player.get_casing(), 3, "§8яу.3 «Панцирь» overclocked: 3 (2 x 1.5)")
	_cast(&"casing", false)
	check_eq(_player.get_casing(), 2, "control: plain 2")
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


## §8яу.4а: a passive one is never overclocked - asked to, it stays plain and its numbers its own:
## «Сопло» +20 %, «Заслон» one blow every third shot (§8яу.66).
func test_passives_stay_plain() -> bool:
	_stage([&"nozzle", &"screen"])
	for id: StringName in [&"nozzle", &"screen"]:
		check(not _controller.drum.overclock(id) and not _controller.drum.is_overclocked(id), "§8яу.4а «%s» not overclocked" % id)
	check_near(_augments.tune(&"aug/nozzle/boost"), 0.2, "«Сопло» +20 %", 0.0001)
	for shot in 3:
		Events.drum_fired.emit(Contracts.shot({"outcome": Drum.OUT_MODULE, "module": &"chain"}))
	var health := _player.get_node(^"Health") as Health
	var hp := health.hp
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 0.0))
	await physics_frames(2)
	check_near(health.hp, hp, "«Заслон» takes the blow after the third shot")
	await seconds(0.7)
	check(not _player.has_screen(), "one every third shot (level 1), not armed again")
	health.apply_hit(HitInfo.make(20.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 0.0))
	check(health.hp < hp, "the second blow lands")
	return true


## §8яу.23: «Выстрели с прошитой карточкой» - an overclocked shot too (a plain
## one nothing); «Конспект» slows those within 5 m; «Возьми прошитую карточку» -
## one overclocked in the drum too; «Зачисти три комнаты подряд на психозе 60+» (§8яу.41).
func test_the_teacher_s_lessons() -> bool:
	_stage([&"chain"])
	MetaStore.set_steps(&"notebook", 2)
	var director := RunDirector.new()
	director.run = RunState.new()
	director.run.upgrades[TeacherTasks.KONSPEKT] = 1
	var teacher := TEACHER_RUN.new()
	add_node(teacher)
	teacher.setup(director, _player, director.plan)
	teacher.bind_drum(_controller)
	teacher.set(&"_active", [TeacherTasks.LESSON_CURSED, TeacherTasks.LESSON_PSY40, TeacherTasks.TEST_BOSS70] as Array[StringName])
	check_eq(TeacherTasks.text_of(TeacherTasks.LESSON_CURSED), "Выстрели с прошитой карточкой", "§8яу.23 the lesson's words")
	check_eq(TeacherTasks.text_of(TeacherTasks.LESSON_PSY40), "Возьми прошитую карточку", "§8яу.23 the second's")
	check_eq(TeacherTasks.text_of(TeacherTasks.TEST_BOSS70), "Зачисти три комнаты подряд на психозе 60+", "§8яу.41 the test's (was 70+)")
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
	Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
	check(MetaStore.tasks_done().has(TeacherTasks.LESSON_PSY40), "§8яяг.14 an overclocked one in the drum at the next room's door: done")
	_controller.set_psychosis_total(65.0)
	for room in 2:
		Events.room_cleared.emit()
		Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
	check(not MetaStore.tasks_done().has(TeacherTasks.TEST_BOSS70), "two rooms at 60+: not yet")
	_controller.set_psychosis_total(55.0)
	Events.room_cleared.emit()
	_controller.set_psychosis_total(80.0)
	for room in 2:
		Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
		Events.room_cleared.emit()
	check(not MetaStore.tasks_done().has(TeacherTasks.TEST_BOSS70), "one under 60 between: counted anew")
	Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
	Events.room_cleared.emit()
	check(MetaStore.tasks_done().has(TeacherTasks.TEST_BOSS70), "§8яу.41 three rooms in a row at 60+: done")
	director.free()
	return true


## Rules §8яяг.14: with one chamber a run the lesson «Возьми прошитую карточку» counts a chamber a card overclocked.
func test_the_lesson_of_a_chamber_a_card_overclocked() -> bool:
	_stage([])
	MetaStore.set_steps(&"notebook", 2)
	var director := RunDirector.new()
	director.run = RunState.new()
	var teacher := TEACHER_RUN.new()
	add_node(teacher)
	teacher.setup(director, _player, director.plan)
	teacher.bind_drum(_controller)
	teacher.begin_run()
	Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
	check(not MetaStore.tasks_done().has(TeacherTasks.LESSON_PSY40), "control: a plain chamber")
	check(Upgrades.PSYCH_CARDS.overload(_controller.drum) >= 0, "control: a card overclocks it")
	Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
	check(MetaStore.tasks_done().has(TeacherTasks.LESSON_PSY40), "the lesson done")
	director.free()
	return true


## The lessons by a flashed taking of the drum, nothing overclocked: the next room's door counts the taking, a shot the
## drum pays for counts itself, and «Конспект» slows by it those within 5 m.
func test_the_lessons_of_a_flashed_taking() -> bool:
	_stage([&"chain"])
	MetaStore.set_steps(&"notebook", 2)
	var director := RunDirector.new()
	director.run = RunState.new()
	director.run.upgrades[TeacherTasks.KONSPEKT] = 1
	var teacher := TEACHER_RUN.new()
	add_node(teacher)
	teacher.setup(director, _player, director.plan)
	teacher.bind_drum(_controller)
	teacher.begin_run()
	var near := _creep(Vector3(0.0, 0.0, -4.5))
	var far := _creep(Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	_controller.drum.hammer = 1
	_controller.loop_shot()
	check(not near.is_slowed(), "a clean drum's shot: no «Конспект»")
	Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
	var done := MetaStore.tasks_done()
	check(not done.has(TeacherTasks.LESSON_CURSED) and not done.has(TeacherTasks.LESSON_PSY40), "control: a clean drum, neither")
	check(_controller.drum.flash(&"chain") and not _controller.drum.has_overclocked(), "control: flashed, not overclocked")
	Events.tier_room_started.emit(Contracts.room({"fight": true, "type": Tiers.FIGHT}))
	check(MetaStore.tasks_done().has(TeacherTasks.LESSON_PSY40), "a flashed one in the drum at the next room's door: done")
	check(not MetaStore.tasks_done().has(TeacherTasks.LESSON_CURSED), "the shot's lesson waits for a shot")
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.drum.hammer = 1
	_controller.loop_shot()
	check(MetaStore.tasks_done().has(TeacherTasks.LESSON_CURSED), "a shot the drum pays for: done")
	check(near.is_slowed() and not far.is_slowed(), "«Конспект» by it: within 5 m slowed, 6 m off not")
	director.free()
	return true
