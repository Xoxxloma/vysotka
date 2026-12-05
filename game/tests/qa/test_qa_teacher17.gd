## Acceptance, rules 8л (task 17, D-054; 11e5f79, a51baba, 9730ca5): the teacher - his
## notebook of tasks, their perks, the route.
## 12: «Тетрадь» 40 opens page 1, 60 page 2, no free page; up to three tasks of the bought
##    pages active, in order (notebook/active 3), seen on his screen and in the pause; a
##    task done - «ЗАДАНИЕ УЧИТЕЛЯ: «…» — выполнено» for 2 s, written to meta.cfg at once;
##    its perk for good, in the upgrades' pool from the next run (the run's pool fixed at
##    the exit), «перк учителя» on its card; a page of lore at the teacher.
##    Page 1: «Пробей броню громилы выстрелом барабана» (a shot, not a hazard) -
##    «Отличник»; «Выстрели проклятой каморой» - «Конспект»; «Дойди до порога психоза 40» -
##    a page of lore only.
## 13: «Отличник» - the shot that broke a brute's armour charges the drum at once;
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
const DIRECTOR_PATH := "res://run/run_director.gd"
const SCREEN_PATH := "res://ui/perk_shop_screen.gd"
const TASKS := "§8л-tasks"
const RUN := "§8л-run"
const SCREEN := "§8л.5"
var META_PATH: String = qa_meta_path("teacher17")

## The rules' pages: [id, kind, text, perk id].
const PAGE_1 := [
	[&"lesson_armor", "урок", "Пробей броню громилы выстрелом барабана", &"otlichnik"],
	[&"lesson_cursed", "урок", "Выстрели проклятой каморой", &"konspekt"],
	[&"lesson_psy40", "урок", "Дойди до порога психоза 40", &""],
]
const PAGE_2 := [
	[&"drill_hazards", "упражнение", "Отбрось трёх врагов в опасность за одну комнату", &"shpargalka"],
	[&"drill_vent", "упражнение", "Пройди вентиляцию без урона", &"dezhurny"],
	[&"test_boss70", "контрольная", "Дойди до босса с психозом 70+", &"peremena"],
]
const ACTIVE_MOST := 3
const SHOWN_SEC := 2.0
const DEZHURNY_SEC := 10.0
const DEZHURNY_CUT := 0.5
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"run/structure": 1.0, &"drum/preset": 3.0, &"meta/perks": 1.0,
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


## One cursed shot (the chamber unsealed by two modules): true when it glitched.
func _cursed_shot() -> bool:
	for i in 7:
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		var count := fired.size()
		await tap(&"drum_fire")
		await physics_frames(2)
		if fired.size() > count and fired[count].get("outcome") == Drum.OUT_GLITCH:
			return true
	return false


# --- 12: the notebook ----------------------------------------------------------------------

## 12: no free page - no tasks before «Тетрадь»; 40 opens page 1 - its three active, in
## order, each with its kind, text and perk; 60 page 2 - its three queued behind them
## (three at most active).
func test_the_notebook_s_pages_and_their_tasks() -> bool:
	if not awaits_in(TASKS_PATH, TASKS, "rules 8l.12: the teacher's tasks (game-developer's TeacherTasks)"):
		return true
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


## 12, 1 (9730ca5): the cursed shot and psychosis 40 - each done once, its line «ЗАДАНИЕ
## УЧИТЕЛЯ: «…» — выполнено» shown 2 s, written to meta.cfg at once; the next of page 2
## active; «Конспект» not in this run's pool, in the next one's, «перк учителя» on its
## card; meta/enabled 0 - none.
func test_a_task_done_its_perk_from_the_next_run() -> bool:
	if not awaits_in(TASKS_PATH, TASKS, "rules 8l.12: a task done (game-developer's TeacherTasks)"):
		return true
	_fresh(200, {&"notebook": 2})
	await _setup(17110)
	var counted := _strs(director.call(&"teacher").call(&"counted"))
	check_eq(counted, _strs([&"lesson_armor", &"lesson_cursed", &"lesson_psy40"]), "§8л.12 the run counts page 1's three")
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	drum.install(1, &"lunge")
	drum.install(2, &"stun")
	check(await _cursed_shot(), "control: the cursed chamber fired")
	await physics_frames(2)
	check(_done.has(&"lesson_cursed"), "§8л.12 «Выстрели проклятой каморой» done: %s" % [_done])
	var line := "ЗАДАНИЕ УЧИТЕЛЯ: «Выстрели проклятой каморой» — выполнено"
	check(_said(line), "§8л.12 «%s»" % line)
	check(_strs(_done_for_good()).has("lesson_cursed"), "§8л.12 written to meta.cfg at once")
	await game_seconds(SHOWN_SEC + 0.5)
	check(not _shown(line), "§8л.12 the line for 2 s")
	check_eq(_state(&"lesson_cursed"), "done", "§8л.12 its state")
	check_eq(_state(&"drill_hazards"), "active", "§8л.12 page 2's first active in its place")
	check(not _strs(director.call(&"run_teacher_perks")).has("konspekt"), "§8л.12 «Конспект» not in this run's pool")
	# Psychosis 40: three more cursed shots of 12.
	for i in 3:
		await game_seconds(0.5)
		await _cursed_shot()
	check(drum.psychosis_accumulated() >= 40.0, "control: psychosis 40 reached: %.0f" % drum.psychosis_accumulated())
	check(_done.has(&"lesson_psy40"), "§8л.12 «Дойди до порога психоза 40» done")
	check_eq(_done.count(&"lesson_cursed"), 1, "§8л.12 a task done once")
	kill(creep)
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
	await _end()
	await _setup(17112, {&"meta/enabled": 0.0})
	check(_strs(director.call(&"run_teacher_perks")).is_empty(), "§8л.8 meta/enabled 0: no teacher's perks in the choice")
	await _end()
	_gone()
	return true


## 12 (the rules' table): the brute's armour broken by a shot counts, by a hazard not.
func test_the_armour_lesson_a_shot_not_a_hazard() -> bool:
	if not awaits_in(TASKS_PATH, TASKS, "rules 8l.12: the armour's lesson (game-developer's TeacherTasks)"):
		return true
	_fresh(200, {&"notebook": 1})
	await _setup(17120)
	var brute := spawn(&"brute", player.global_position + _inward() * 6.0)
	await physics_frames(3)
	Events.emit_signal(&"guard_broken", brute, Guards.ARMOR, Guards.CAUSE_HAZARD)
	await physics_frames(2)
	check(not _done.has(&"lesson_armor"), "§8л.12 the armour broken by a hazard: not the lesson")
	Events.emit_signal(&"guard_broken", brute, Guards.ARMOR, Guards.CAUSE_SHOT)
	await physics_frames(2)
	check(_done.has(&"lesson_armor"), "§8л.12 broken by a shot of the drum: done")
	kill(brute)
	await _end()
	_gone()
	return true


# --- 13: the teacher's perks ---------------------------------------------------------------

## 13: «Дежурный» - the first 10 s of each fight room the harm -50 %; «Отличник» - the shot
## that broke a brute's armour charges the drum at once.
func test_dezhurny_and_otlichnik() -> bool:
	if not awaits_in(DIRECTOR_PATH, RUN, "rules 8l.13: the teacher's perks in a run (game-developer's director)"):
		return true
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
	# «Отличник».
	director.call(&"grant_upgrade", &"otlichnik")
	var brute := spawn(&"brute", player.global_position + _inward() * 4.0)
	await physics_frames(3)
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	await physics_frames(1)
	check(not drum.is_ready(), "control: the drum spent")
	Events.emit_signal(&"guard_broken", brute, Guards.ARMOR, Guards.CAUSE_SHOT)
	await physics_frames(2)
	check(drum.is_ready(), "§8л.13 «Отличник»: the shot that broke the armour charges the drum at once")
	kill(brute)
	kill(source)
	await _end()
	_gone()
	return true


# --- the route: «Переброс», «Фора», «Разведка» ---------------------------------------------

## «Переброс» once a run, twice at two; «Фора» one upgrade at the exit, two at two, its
## record; meta/enabled 0 - neither. («Разведка» at a fork: not yet - the fork's path.)
func test_reroll_and_head_start() -> bool:
	if not awaits_in(DIRECTOR_PATH, RUN, "rules 8l: the route's purchases (game-developer's director)"):
		return true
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
	if not awaits_in(DIRECTOR_PATH, RUN, "rules 8l.9: the record (game-developer's director)"):
		return true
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
func test_the_tasks_in_the_pause() -> bool:
	if not awaits_in(SCREEN_PATH, SCREEN, "rules 8l.12: the tasks in the pause (game-developer2's screens)"):
		return true
	if not awaits_in(TASKS_PATH, TASKS, "rules 8l.12: the tasks (game-developer's TeacherTasks)"):
		return true
	for pages in [0, 1]:
		_fresh(0, {&"notebook": pages})
		await _setup(17160 + pages)
		await press_key(KEY_ESCAPE)
		await frames(3)
		var label: Label = null
		for node in tree.root.find_children("Tasks", "Label", true, false):
			label = node
		check(tree.paused, "control: the pause")
		if pages == 0:
			check(label == null or not label.is_visible_in_tree(), "§8л.12 no tasks, no line in the pause")
		else:
			check(label != null and label.is_visible_in_tree(), "§8л.12 the tasks in the pause")
			if label != null:
				var lines := label.text.strip_edges().split("\n")
				check_eq(lines[0], "Задания учителя:", "§8л.12 its head")
				check_eq(lines.size(), 1 + ACTIVE_MOST, "§8л.12 a line each of the three: %s" % [lines])
				for row: Array in PAGE_1:
					check(label.text.contains(row[2]), "§8л.12 «%s» in the pause" % row[2])
		await press_key(KEY_ESCAPE)
		await frames(3)
		await _end()
	_gone()
	return true
