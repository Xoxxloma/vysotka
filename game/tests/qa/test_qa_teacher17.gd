## Acceptance, rules 8л (task 17, D-054; 11e5f79, a51baba, 9730ca5): the teacher - his
## notebook of tasks, their perks, the route.
## 12: «Тетрадь» 40 opens page 1, 60 page 2, no free page; up to three tasks of the bought
##    pages active, in order (notebook/active 3), seen on his screen and in the pause; a
##    task done - «ЗАДАНИЕ УЧИТЕЛЯ: «…» — выполнено» for 2 s, written to meta.cfg at once;
##    its perk for good, in the upgrades' pool from the next run (the run's pool fixed at
##    the exit), «перк учителя» on its card; a page of lore at the teacher.
##    Page 1: «Убей двоих врагов одним выстрелом барабана» (task 65; was «Пробей броню громилы
##    выстрелом барабана») - «Отличник»; §8яу.23 (task 50): «Выстрели перепрошитой каморой» - «Конспект» (after an
##    overclocked shot the enemies within 5 m slowed by half for 3 s); «Поставь перепрошитый
##    модуль» - a page of lore only; page 2's test «Зачисти три комнаты подряд на психозе 60+» (§8яу.41,
##    batch 58: the mark 70 gone, the test at 60; its id test_boss70 as it was).
## 13: «Отличник» - the shot that killed two charges the drum at once (task 65; once in 4 s);
##    «Дежурный» - the first 10 s of each fight room the harm -50 %.
## 8: meta/enabled 0 - no teacher's perks in the choice.
## «Переброс» once a run (twice at two), «Фора» one upgrade (two at two), «Разведка» the
## rooms of a path. 9: the playtest's record.
##
## The code, as game-developer named it (his letters, 5 December): TeacherTasks.tasks()
## [{id, page, kind, text, perk, perk_id, state}], active_ids(); director.teacher().counted(),
## run_teacher_perks(), grant_upgrade(id), taken_upgrades(), rerolls_left(),
## head_start_ids(), scouted_rooms(path); Events.teacher_task_done(id, text),
## Events.guard_broken(enemy, Guards.ARMOR, cause); RunLog events "meta_exit",
## "teacher_task", "head_start"; markers «§8л-tasks» in res://run/teacher_tasks.gd,
## «§8л-run» in res://run/run_director.gd. game-developer2's PerkShopScreen task_info(id),
## Page_<id>, open_page, page_text; PauseOverlay's «Tasks». PENDING until each marker.
extends "res://tests/qa/qa_base.gd"

const PERKS := preload("res://tests/qa/test_qa_perks17.gd")
const TASKS_PATH := "res://run/teacher_tasks.gd"
const PERKS_PATH := "res://run/meta_perks.gd"
const TASKS := "§8л-tasks"
const RUN := "§8л-run"
var META_PATH: String = qa_meta_path("teacher17")

## The rules' pages: [id, kind, text, perk id].
const PAGE_1 := [
	[&"lesson_armor", "урок", "Убей двоих врагов одним выстрелом барабана", &"otlichnik"],
	[&"lesson_cursed", "урок", "Выстрели перепрошитой каморой", &"konspekt"],
	[&"lesson_psy40", "урок", "Поставь перепрошитый модуль", &""],
]
const PAGE_2 := [
	[&"drill_hazards", "упражнение", "Отбрось трёх врагов в опасность за одну комнату", &"shpargalka"],
	[&"drill_vent", "упражнение", "Пройди вентиляцию без урона", &"dezhurny"],
	# Task 67.2: no perk - «Перемена» is a rest's action; the test gives +1 swap (TeacherTasks.swap_bonus).
	[&"test_boss70", "контрольная", "Зачисти три комнаты подряд на психозе 60+", &""],
]
const ACTIVE_MOST := 3
const SHOWN_SEC := 2.0
const DEZHURNY_SEC := 10.0
const DEZHURNY_CUT := 0.5
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"run/structure": 1.0, &"drum/preset": 7.0, &"meta/perks": 1.0,
}

var _done: Array[StringName] = []


func _perks() -> Script:
	return load(PERKS_PATH) as Script if ResourceLoader.exists(PERKS_PATH) else null


func _tasks_script() -> Script:
	return load(TASKS_PATH) as Script if ResourceLoader.exists(TASKS_PATH) else null


func _fresh(scrap: int = 0, steps: Dictionary = {}) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for id: StringName in steps:
		PERKS._store().call(&"set_steps", id, int(steps[id]))


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	_done.clear()
	if not Events.is_connected(&"teacher_task_done", _on_task_done):
		Events.connect(&"teacher_task_done", _on_task_done)
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)


func _end() -> void:
	if Events.is_connected(&"teacher_task_done", _on_task_done):
		Events.disconnect(&"teacher_task_done", _on_task_done)
	await finish()


func _on_task_done(id: StringName, _text: String) -> void:
	_done.append(id)


## The tasks of the bought pages: id -> {kind, text, perk_id, state, page}.
func _tasks() -> Dictionary:
	var out := {}
	for entry: Dictionary in _tasks_script().call(&"tasks"):
		out[StringName(entry.get("id", &""))] = entry
	return out


func _state(id: StringName) -> String:
	return String((_tasks().get(id, {}) as Dictionary).get("state", ""))


func _done_for_good() -> Array:
	return PERKS._store().call(&"tasks_done")


func _strs(ids: Variant) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in ids:
		out.append(String(id))
	out.sort()
	return out


## True when a visible text of the overlay or a caption says `text`.
func _said(text: String) -> bool:
	for caption in captions:
		if caption.contains(text):
			return true
	return _shown(text)


func _shown(text: String) -> bool:
	if overlay == null:
		return false
	for node in overlay.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and label.text.contains(text):
			return true
	return false


func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


## One shot of the overclocked chamber `chamber` by F (§8яу.23: the lesson's shot): true when it fired
## overclocked.
func _overclocked_shot(chamber: int) -> bool:
	drum.drum.hammer = chamber
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var count := fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	return fired.size() > count and fired[count].get("outcome") == Drum.OUT_MODULE and bool(fired[count].get("overclocked", false))


## §8яу.23: «Поставь перепрошитый модуль» by the game's own way - an elite's container in a cleared room,
## E, the first card (every card overclocked: aug/overclock_t1 1), an empty chamber. The augment taken.
func _take_an_overclocked_augment(run_seed: int) -> StringName:
	if not Events.is_connected(&"teacher_task_done", _on_task_done):
		Events.connect(&"teacher_task_done", _on_task_done)
	await start_main(run_seed, CALM.merged({&"aug/overclock_t1": 1.0}, true))
	no_hit_stop()
	await physics_frames(10)
	var elite := spawn(&"creep", player.global_position + _inward() * 2.0, false, true)
	var until := clock.now + 1.5
	while not elite.is_active() and clock.now < until:
		await physics_frames(1)
	kill(elite)
	await physics_frames(3)
	await clear_room(120.0)
	await physics_frames(5)
	var boxes: Array = director.call(&"get_augment_pickups")
	if boxes.is_empty():
		return &""
	var box: Node3D = boxes[0]
	place_player(box.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(3)
	await press_key(KEY_1)
	await physics_frames(3)
	var id: StringName = &""
	if overlay.chambers.is_open():
		id = overlay.chambers.augment()
		var allowed: Array[int] = overlay.chambers.allowed()
		if not allowed.is_empty():
			await press_key([KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6][allowed[0]])
			await physics_frames(3)
	return id


# --- 12: the notebook ----------------------------------------------------------------------

## 12: no free page - no tasks before «Тетрадь»; 40 opens page 1 - its three active, in
## order, each with its kind, text and perk; 60 page 2 - its three queued behind them
## (three at most active).
func test_the_notebook_s_pages_and_their_tasks() -> bool:
	_fresh(200)
	await _setup(17101)
	check(_tasks().is_empty(), "§8л.12 no free page: no tasks before «Тетрадь»: %s" % [_tasks().keys()])
	check(bool(_perks().call(&"buy", &"notebook")), "control: «Тетрадь» 1 bought")
	var tasks := _tasks()
	for row: Array in PAGE_1:
		var entry: Dictionary = tasks.get(row[0], {})
		check_eq(String(entry.get("state", "")), "active", "§8л.12 page 1 «%s» active" % row[2])
		check_eq(String(entry.get("kind", "")), row[1], "§8л.12 «%s» a %s" % [row[2], row[1]])
		check(String(entry.get("text", "")).contains(row[2]), "§8л.12 its text «%s»: %s" % [row[2], entry.get("text", "")])
		check_eq(StringName(entry.get("perk_id", &"")), row[3], "§8л.12 «%s» gives «%s»" % [row[2], row[3]])
	check(bool(_perks().call(&"buy", &"notebook")), "control: «Тетрадь» 2 bought")
	tasks = _tasks()
	for row: Array in PAGE_2:
		var entry: Dictionary = tasks.get(row[0], {})
		check_eq(String(entry.get("state", "")), "queued", "§8л.12 page 2 «%s» waits: three at most active" % row[2])
		check_eq(StringName(entry.get("perk_id", &"")), row[3], "§8л.12 «%s» gives «%s»" % [row[2], row[3]])
	check_eq(_strs(_tasks_script().call(&"active_ids")).size(), ACTIVE_MOST, "§8л.12 three active")
	check_near(Tuning.default_of(&"notebook/active"), float(ACTIVE_MOST), "§8л.12 notebook/active 3")
	await _end()
	_gone()
	return true


## 12, 1 (9730ca5) with §8яу.23 (task 50): an overclocked shot (a plain one not) and an overclocked
## module put in - each done once, its line «ЗАДАНИЕ УЧИТЕЛЯ: «…» — выполнено» shown 2 s, written to
## meta.cfg at once; the next of page 2 active; «Конспект» not in this run's pool, in the next one's,
## «перк учителя» on its card, its slow within 5 m after an overclocked shot; meta/enabled 0 - none.
func test_a_task_done_its_perk_from_the_next_run() -> bool:
	_fresh(200, {&"notebook": 2})
	await _setup(17110)
	var counted := _strs(director.call(&"teacher").call(&"counted"))
	check_eq(counted, _strs([&"lesson_armor", &"lesson_cursed", &"lesson_psy40"]), "§8л.12 the run counts page 1's three")
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	drum.install(1, &"lunge")
	drum.install(2, &"stun", true)
	drum.drum.hammer = 1
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await physics_frames(2)
	check(not _done.has(&"lesson_cursed"), "§8яу.23 a plain shot («Стриж»): not the lesson")
	await game_seconds(0.5)
	check(await _overclocked_shot(2), "control: the overclocked «Помеха» fired")
	await physics_frames(2)
	check(_done.has(&"lesson_cursed"), "§8яу.23 «Выстрели перепрошитой каморой» done: %s" % [_done])
	var line := "ЗАДАНИЕ УЧИТЕЛЯ: «Выстрели перепрошитой каморой» — выполнено"
	check(_said(line), "§8л.12 «%s»" % line)
	check(_strs(_done_for_good()).has("lesson_cursed"), "§8л.12 written to meta.cfg at once")
	await game_seconds(SHOWN_SEC + 0.5)
	check(not _shown(line), "§8л.12 the line for 2 s")
	check_eq(_state(&"lesson_cursed"), "done", "§8л.12 its state")
	check_eq(_state(&"drill_hazards"), "active", "§8л.12 page 2's first active in its place")
	check(not _strs(director.call(&"run_teacher_perks")).has("konspekt"), "§8л.12 «Конспект» not in this run's pool")
	await game_seconds(0.5)
	await _overclocked_shot(2)
	check_eq(_done.count(&"lesson_cursed"), 1, "§8л.12 a task done once")
	check(not _done.has(&"lesson_psy40"), "§8яу.23 «Поставь перепрошитый модуль» not by a shot")
	kill(creep)
	await _end()
	# «Поставь перепрошитый модуль»: an overclocked augment taken from a container.
	var taken := await _take_an_overclocked_augment(17113)
	check(taken != &"" and drum.drum.is_overclocked(taken), "control: an overclocked augment put in: %s" % taken)
	check(_done.has(&"lesson_psy40"), "§8яу.23 «Поставь перепрошитый модуль» done: %s" % [_done])
	await _end()
	# The next run: «Конспект» in the pool, a teacher's perk; no perk of the lesson of 40.
	await _setup(17111)
	var pool := _strs(director.call(&"run_teacher_perks"))
	check(pool.has("konspekt"), "§8л.12 the next run's pool has «Конспект»: %s" % [pool])
	check_eq(pool.size(), 1, "§8л.12 and only it: the lesson of 40 gives a page, no perk")
	var card: Dictionary = PERKS._global(&"Upgrades").call(&"card", &"konspekt")
	check(bool(card.get("teacher", false)), "§8л.12 its card «перк учителя»: %s" % [card])
	var offer: Array = PERKS._global(&"Upgrades").call(&"candidates", {}, director.call(&"run_teacher_perks"))
	check(offer.has(&"konspekt"), "§8л.12 the choice may offer it")
	# §8яу.23 «Конспект» taken: after an overclocked shot those within 5 m slowed (by half, 3 s), one at 6 m not.
	director.grant_upgrade(&"konspekt")
	var near := spawn(&"creep", player.global_position + _inward() * 4.5)
	var far := spawn(&"creep", player.global_position - _inward() * 6.0)
	await game_seconds(1.6)
	near.global_position = player.global_position + _inward() * 4.5
	far.global_position = player.global_position - _inward() * 6.0
	drum.install(2, &"casing", true)
	await physics_frames(2)
	check(await _overclocked_shot(2), "control: the overclocked «Панцирь» fired (no damage, no push)")
	await physics_frames(2)
	check(near.is_slowed(), "§8яу.23 «Конспект»: 4.5 m off - slowed")
	check(not far.is_slowed(), "§8яу.23 «Конспект»: 6 m off - not")
	await _end()
	await _setup(17112, {&"meta/enabled": 0.0})
	check(_strs(director.call(&"run_teacher_perks")).is_empty(), "§8л.8 meta/enabled 0: no teacher's perks in the choice")
	await _end()
	_gone()
	return true


## 12 (the rules' table; task 65): two enemies killed by one shot of the drum count; the
## armour broken by a shot does not any more.
func test_the_armour_lesson_a_shot_not_a_hazard() -> bool:
	_fresh(200, {&"notebook": 1})
	await _setup(17120)
	var brute := spawn(&"brute", player.global_position + _inward() * 6.0)
	await physics_frames(3)
	Events.emit_signal(&"guard_broken", brute, Guards.ARMOR, Guards.CAUSE_SHOT)
	await physics_frames(2)
	check(not _done.has(&"lesson_armor"), "65 the armour broken by a shot: not the lesson now")
	await _two_by_one_shot()
	check(_done.has(&"lesson_armor"), "65 two killed by one shot of the drum: done")
	kill(brute)
	await _end()
	_gone()
	return true


## Task 65: a shot of the drum (F), and two creeps killed by its hits.
func _two_by_one_shot() -> void:
	var a := spawn(&"creep", player.global_position + _inward() * 5.0)
	var b := spawn(&"creep", player.global_position + _inward() * 5.0 + Vector3(1.0, 0.0, 0.0))
	await physics_frames(3)
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await physics_frames(1)
	for enemy: Enemy in [a, b]:
		enemy.hurtbox.take_hit(HitInfo.make(enemy.health.hp + 100.0, HitInfo.KIND_DRUM, player, Vector3.FORWARD, 0.0, &"wave"))
	await physics_frames(2)


# --- 13: the teacher's perks ---------------------------------------------------------------

## 13: «Дежурный» - the first 10 s of each fight room the harm -50 %; «Отличник» - the shot
## that broke a brute's armour charges the drum at once.
func test_dezhurny_and_otlichnik() -> bool:
	_fresh()
	await _setup(17130)
	var source := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	director.call(&"grant_upgrade", &"dezhurny")
	await physics_frames(2)
	var room_began := clock.now
	var hp := player.health.hp
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, source, Vector3.FORWARD))
	await physics_frames(1)
	check_near(hp - player.health.hp, 8.0 * DEZHURNY_CUT, "§8л.13 «Дежурный»: in the first 10 s a blow of 8 takes 4", 0.01)
	player.health.hp = player.health.max_hp
	await game_seconds(DEZHURNY_SEC + 0.5 - (clock.now - room_began))
	hp = player.health.hp
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, source, Vector3.FORWARD))
	await physics_frames(1)
	check_near(hp - player.health.hp, 8.0, "§8л.13 «Дежурный»: after 10 s the whole 8", 0.01)
	# «Отличник» (task 65): the shot that killed two.
	director.call(&"grant_upgrade", &"otlichnik")
	var spent := [false]
	var on_fired := func(_result: Dictionary) -> void: spent[0] = not drum.is_ready()
	Events.drum_fired.connect(on_fired)
	await _two_by_one_shot()
	Events.drum_fired.disconnect(on_fired)
	check(spent[0], "control: the drum spent by the shot")
	check(drum.is_ready(), "§8л.13 «Отличник» (65): the shot that killed two charges the drum at once")
	kill(source)
	await _end()
	_gone()
	return true


# --- the route: «Переброс», «Фора», «Разведка» ---------------------------------------------

## «Переброс» once a run, twice at two; «Фора» one upgrade at the exit, two at two, its
## record; meta/enabled 0 - neither. («Разведка» at a fork: not yet - the fork's path.)
func test_reroll_and_head_start() -> bool:
	_fresh()
	await _setup(17140)
	check_eq(int(director.call(&"rerolls_left")), 0, "control: no «Переброс» bought, none")
	check(Array(director.call(&"head_start_ids")).is_empty(), "control: no «Фора», no upgrade given")
	await _end()
	for steps in [1, 2]:
		_fresh(0, {&"reroll": steps, &"head_start": steps})
		await _setup(17141 + steps)
		check_eq(int(director.call(&"rerolls_left")), steps, "§8л «Переброс» %d: %d a run" % [steps, steps])
		var given: Array = director.call(&"head_start_ids")
		check_eq(given.size(), steps, "§8л «Фора» %d: the run begins with %d: %s" % [steps, steps, given])
		for id: Variant in given:
			check(Dictionary(director.call(&"taken_upgrades")).has(id), "§8л «Фора»: «%s» taken" % id)
		var events: Array = (main.get(&"run_log") as RunLog).snapshot()["events"]
		var logged := false
		for event: Dictionary in events:
			logged = logged or String(event.get("type", "")) == "head_start"
		check(logged, "§8л.9 the record of «Фора»")
		await _end()
	_fresh(0, {&"reroll": 1, &"head_start": 1})
	await _setup(17145, {&"meta/enabled": 0.0})
	check_eq(int(director.call(&"rerolls_left")), 0, "§8л.8 meta/enabled 0: no «Переброс»")
	check(Array(director.call(&"head_start_ids")).is_empty(), "§8л.8 meta/enabled 0: no «Фора»")
	await _end()
	_gone()
	return true


# --- 9: the record; 12: the pause and the screen --------------------------------------------

## 9: the run's record of the meta at its exit - the steps bought and the tasks done.
func test_the_record_of_the_meta() -> bool:
	_fresh(0, {&"health": 2, &"fists": 1, &"notebook": 1})
	await _setup(17150)
	var exit := {}
	for event: Dictionary in (main.get(&"run_log") as RunLog).snapshot()["events"]:
		if String(event.get("type", "")) == "meta_exit":
			exit = event
	check(not exit.is_empty(), "§8л.9 the record of the exit")
	var steps: Dictionary = exit.get("steps", {})
	check_eq(int(steps.get("health", steps.get(&"health", -1))), 2, "§8л.9 the steps bought: «Здоровье» 2: %s" % [steps])
	check_eq(int(steps.get("fists", steps.get(&"fists", -1))), 1, "§8л.9 «Кулаки» 1")
	check(exit.has("tasks_done"), "§8л.9 and the tasks done")
	await _end()
	_gone()
	return true


## 12: the active tasks in the pause - «Задания учителя:» and a line each; none, no line.
## Task 47.3 (eb61d786, the lead's acceptance): on the pause's «Прокачка» (its label «Tasks»
## inside BuildScreen), not on the clean pause itself.
func test_the_tasks_in_the_pause() -> bool:
	for pages in [0, 1]:
		_fresh(0, {&"notebook": pages})
		await _setup(17160 + pages)
		await press_key(KEY_ESCAPE)
		await frames(3)
		check(tree.paused, "control: the pause")
		var pause := main.get_node(^"PauseOverlay") as PauseOverlay
		var on_pause: Array = tree.root.find_children("Tasks", "Label", true, false).filter(func(node: Node) -> bool: return (node as Label).is_visible_in_tree())
		check(on_pause.is_empty(), "§8н.3 (47.3) the clean pause: no tasks on it")
		await click(pause.find_child("Build", true, false) as Button)
		await frames(3)
		check(pause.is_build_open(), "control: «Прокачка» open")
		var label := pause.build_screen().find_child("Tasks", true, false) as Label
		if pages == 0:
			check(label == null or not label.is_visible_in_tree(), "§8л.12 no tasks, no line on «Прокачка»")
		else:
			check(label != null and label.is_visible_in_tree(), "§8л.12 (47.3) the tasks on the pause's «Прокачка»")
			if label != null:
				var lines := label.text.strip_edges().split("\n")
				check_eq(lines[0], "Задания учителя:", "§8л.12 its head")
				check_eq(lines.size(), 1 + ACTIVE_MOST, "§8л.12 a line each of the three: %s" % [lines])
				for row: Array in PAGE_1:
					check(label.text.contains(row[2]), "§8л.12 «%s» in the pause" % row[2])
		# Esc: «Прокачка» back to the pause, then the pause off.
		await press_key(KEY_ESCAPE)
		await frames(3)
		await press_key(KEY_ESCAPE)
		await frames(3)
		await _end()
	_gone()
	return true
