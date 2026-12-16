## Task 65 (the lead 16.12, the author: «переделывай»; rules §8л.12-13, §8ящ.3): the
## strong strike breaks an armour as a shot (`HitInfo.as_shot`) but is no shot of the
## drum - its own cause in Events.guard_broken (Guards.CAUSE_AS_SHOT), the fight as it
## was. The teacher's first lesson (its id `lesson_armor` kept: a save that holds it
## done keeps it done, and «Отличник» open) is «Убей двоих врагов одним выстрелом
## барабана»; «Отличник»: a shot that killed two and more charges the shot (F) at
## once, not oftener than once in `perk/teacher/otlichnik_every` 4 s.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_teacher_shot65"
const COOLDOWN := 6.0
const EVERY := 4.0

var _player: Player
var _controller: DrumController
var _director: RunDirector
var _teacher: TeacherTasks
var _done: Array[StringName] = []
var _broken: Array = []


func cleanup() -> void:
	super.cleanup()
	for pair: Array in [[Events.teacher_task_done, _on_done], [Events.guard_broken, _on_broken]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", float(Guards.LOOP_PRESET))
	DrumController.numbers_of = -99
	if _director != null and is_instance_valid(_director):
		_director.free()
	_director = null


func _on_done(id: StringName, _text: String) -> void:
	_done.append(id)


func _on_broken(enemy: Node3D, guard: StringName, cause: StringName) -> void:
	_broken.append([enemy, guard, cause])


## The hero, the loop's drum charged in a fight, the teacher's notebook (page 1)
## counted; `otlichnik` - the run has taken «Отличник».
func _stage(otlichnik: bool) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(Guards.LOOP_PRESET))
	DrumController.numbers_of = -99
	for knob: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"drum/cooldown", COOLDOWN], [&"meta/perks", 1.0], [&"meta/enabled", 1.0]]:
		Tuning.add_modifier(SOURCE, knob[0], Tuning.Op.SET, knob[1])
	MetaStore.set_steps(&"notebook", 1)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_director = RunDirector.new()
	_director.run = RunState.start(65)
	if otlichnik:
		_director.run.upgrades[TeacherTasks.OTLICHNIK] = 1
	_teacher = TeacherTasks.new()
	add_node(_teacher)
	_teacher.setup(_director, _player)
	_teacher.bind_drum(_controller)
	_teacher.begin_run()
	_done = []
	if not Events.teacher_task_done.is_connected(_on_done):
		Events.teacher_task_done.connect(_on_done)


## A creep that the shot's own blow does not kill (1000 health): the test kills it.
func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	return enemy


## Fires F (the drum charged first) and returns the module of the shot.
func _shoot() -> StringName:
	if not _controller.is_ready():
		_controller.advance(_controller.cooldown_left() + 0.01)
	var module := _controller.drum.module_at(_controller.drum.shot_chamber(true))
	check(_controller.fire(), "control: F fired")
	return module


## `enemy` killed by a hit of the drum's shot `module` from the hero.
func _kill_by_shot(enemy: Enemy, module: StringName) -> void:
	enemy.hurtbox.take_hit(HitInfo.make(enemy.health.hp + 100.0, HitInfo.KIND_DRUM, _player, Vector3.FORWARD, 0.0, module))


func test_the_lesson_and_the_perk() -> bool:
	var lesson := TeacherTasks.task(TeacherTasks.LESSON_ARMOR)
	check_eq(lesson.get("text", ""), "Убей двоих врагов одним выстрелом барабана", "65 the lesson's words")
	check_eq(lesson.get("perk", &""), TeacherTasks.OTLICHNIK, "its perk «Отличник»")
	check_eq(TeacherTasks.perk_title(TeacherTasks.OTLICHNIK), "Отличник", "its title")
	check(TeacherTasks.perk_line(TeacherTasks.OTLICHNIK).contains("двоих") and TeacherTasks.perk_line(TeacherTasks.OTLICHNIK).contains("4 с"), "its line: two kills, once in 4 s - %s" % TeacherTasks.perk_line(TeacherTasks.OTLICHNIK))
	check_near(Tuning.default_of(&"perk/teacher/otlichnik_every"), EVERY, "65 `perk/teacher/otlichnik_every` 4 s")
	return true


## One kill a shot, twice: not the lesson. Two kills of one shot: done.
func test_two_kills_of_one_shot_are_the_lesson() -> bool:
	_stage(false)
	var creeps: Array[Enemy] = []
	for i in 4:
		creeps.append(_creep(Vector3(-3.0 + 2.0 * i, 0.0, -4.0)))
	await physics_frames(2)
	check(_teacher.counted().has(TeacherTasks.LESSON_ARMOR), "control: the lesson counted")
	var module := _shoot()
	_kill_by_shot(creeps[0], module)
	await physics_frames(1)
	module = _shoot()
	_kill_by_shot(creeps[1], module)
	await physics_frames(1)
	check(not _done.has(TeacherTasks.LESSON_ARMOR), "65 a kill a shot - not the lesson")
	module = _shoot()
	_kill_by_shot(creeps[2], module)
	_kill_by_shot(creeps[3], module)
	await physics_frames(1)
	check(_done.has(TeacherTasks.LESSON_ARMOR), "65 two kills of one shot - the lesson done")
	return true


## Two killed by the fists after a shot, or the armour broken by the strike: no lesson.
func test_not_the_fists_nor_the_strike() -> bool:
	_stage(false)
	var a := _creep(Vector3(-1.0, 0.0, -4.0))
	var b := _creep(Vector3(1.0, 0.0, -4.0))
	await physics_frames(2)
	_shoot()
	for enemy in [a, b]:
		enemy.hurtbox.take_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0, Strike.TAG))
	await physics_frames(1)
	check(not _done.has(TeacherTasks.LESSON_ARMOR), "65 two killed by the fists - not the lesson")
	Events.guard_broken.emit(a, Guards.ARMOR, Guards.CAUSE_AS_SHOT)
	await physics_frames(1)
	check(not _done.has(TeacherTasks.LESSON_ARMOR), "65 the armour broken by the strike - not the lesson")
	return true


## «Отличник»: the shot that killed two charges the drum at once; one killing two
## again within 4 s - not; after 4 s - again.
func test_otlichnik_charges_the_shot_once_in_4_s() -> bool:
	_stage(true)
	var creeps: Array[Enemy] = []
	for i in 6:
		creeps.append(_creep(Vector3(-5.0 + 2.0 * i, 0.0, -4.0)))
	await physics_frames(2)
	var module := _shoot()
	check(not _controller.is_ready(), "control: the drum spent")
	_kill_by_shot(creeps[0], module)
	await physics_frames(1)
	check(not _controller.is_ready(), "65 one kill - not charged")
	_kill_by_shot(creeps[1], module)
	await physics_frames(1)
	check(_controller.is_ready(), "65 «Отличник»: two kills of one shot - charged at once")
	module = _shoot()
	_kill_by_shot(creeps[2], module)
	_kill_by_shot(creeps[3], module)
	await physics_frames(1)
	check(not _controller.is_ready(), "65 «Отличник»: not again within 4 s")
	_controller.advance(_controller.cooldown_left() + 0.01)
	await seconds(EVERY + 0.1)
	module = _shoot()
	_kill_by_shot(creeps[4], module)
	_kill_by_shot(creeps[5], module)
	await physics_frames(1)
	check(_controller.is_ready(), "65 «Отличник»: after 4 s again")
	return true


## §8ящ.3: the strike breaks a brute's armour as a shot in the fight, its own cause
## (Guards.CAUSE_AS_SHOT) in the event; a shot of the drum - CAUSE_SHOT.
func test_the_strike_s_cause_is_its_own() -> bool:
	_stage(false)
	_broken = []
	Events.guard_broken.connect(_on_broken)
	var struck := BRUTE_SCENE.instantiate() as Brute
	struck.setup(null, null)
	struck.position = Vector3(-2.0, 0.0, -4.0)
	add_node(struck)
	var shot := BRUTE_SCENE.instantiate() as Brute
	shot.setup(null, null)
	shot.position = Vector3(2.0, 0.0, -4.0)
	add_node(shot)
	await physics_frames(2)
	var hit := HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0, Strike.TAG)
	hit.as_shot = true
	struck.hurtbox.take_hit(hit)
	shot.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_DRUM, _player, Vector3.FORWARD, 0.0, &"wave"))
	await physics_frames(1)
	check(not struck.armor().is_intact(), "§8ящ.3 the strike breaks the armour as a shot")
	check(_broken.has([struck, Guards.ARMOR, Guards.CAUSE_AS_SHOT]), "65 its cause its own: %s" % [_broken])
	check(_broken.has([shot, Guards.ARMOR, Guards.CAUSE_SHOT]), "65 a shot's - the shot: %s" % [_broken])
	check(not _done.has(TeacherTasks.LESSON_ARMOR), "65 neither is the lesson")
	return true
