## The teacher's notebook (rules §8л.12-13, §8л-tasks): the tasks of the pages bought, up to `notebook/active` active
## in order; one done is kept in the meta file at once, its perk joins the next runs' pool and a lore page opens.
## The rules: the tasks, the perks, the pages and what the screens read. In a run its node (run/teacher_run.gd)
## counts the active tasks and does the perks taken.
class_name TeacherTasks
extends RefCounted

## «Убей двоих врагов одним выстрелом барабана». The task ids never change: a save holds them done.
const LESSON_ARMOR := &"lesson_armor"
## §8яу.23: «Выстрели перепрошитой каморой», «Поставь перепрошитый модуль».
const LESSON_CURSED := &"lesson_cursed"
const LESSON_PSY40 := &"lesson_psy40"
const DRILL_HAZARDS := &"drill_hazards"
const DRILL_VENT := &"drill_vent"
## §8яу.23: «Зачисти три комнаты подряд на психозе 60+».
const TEST_BOSS70 := &"test_boss70"

const OTLICHNIK := &"otlichnik"
const KONSPEKT := &"konspekt"
const SHPARGALKA := &"shpargalka"
const DEZHURNY := &"dezhurny"

const LESSON := &"lesson"
const DRILL := &"drill"
const TEST := &"test"

## The tasks of pages 1-2 in order (§8л.12): {id, page, kind, perk}.
const TASKS: Array[Dictionary] = [
	{"id": LESSON_ARMOR, "page": 1, "kind": LESSON, "perk": OTLICHNIK},
	{"id": LESSON_CURSED, "page": 1, "kind": LESSON, "perk": KONSPEKT},
	{"id": LESSON_PSY40, "page": 1, "kind": LESSON, "perk": &""},
	{"id": DRILL_HAZARDS, "page": 2, "kind": DRILL, "perk": SHPARGALKA},
	{"id": DRILL_VENT, "page": 2, "kind": DRILL, "perk": DEZHURNY},
	{"id": TEST_BOSS70, "page": 2, "kind": TEST, "perk": &""},
]
## The tests whose «done» gives +1 swap in a rest room a run (run/rest_swaps.gd)
## (page 3's test «Пройди ярус, не взяв ни одного улучшения здоровья», §8л.14, joins
## when its page is sold).
const SWAP_TESTS: Array[StringName] = [TEST_BOSS70]
## What such a test gives, where a task shows its perk (tasks()).
const SWAP_LINE := &"TASK_GIVES_SWAP"
## The perks (§8л.13); their words the cards' (CardTable.TEXTS).
const PERKS: Array[StringName] = [OTLICHNIK, KONSPEKT, SHPARGALKA, DEZHURNY]
## The pages there are (§8л: 3-5 later) and those sold now.
const PAGES_ALL := 5
const PAGES_SOLD := 2
## Rules §8яу.23: the test's psychosis (whatever «Порог» moves) and its rooms in a row.
const PSY_TEST := 60.0
const TEST_ROOMS := 3
## The hazards' task: different enemies in one fighting room.
const HAZARDS_NEEDED := 3
## The kills of one shot for the lesson and «Отличник».
const SHOT_KILLS := 2
const TUNING: Dictionary[StringName, float] = {
	&"notebook/active": 3.0,
	&"perk/teacher/konspekt_sec": 3.0,
	&"perk/teacher/konspekt_slow": 0.7,
	## §8яу.23: «Конспект»'s reach round the hero.
	&"perk/teacher/notes_radius": 5.0,
	&"perk/teacher/shpargalka_charges": 1.0,
	&"perk/teacher/dezhurny_sec": 10.0,
	&"perk/teacher/dezhurny_cut": 0.5,
	## «Отличник» charges the drum no oftener than once in this many seconds.
	&"perk/teacher/otlichnik_every": 4.0,
}
## The strings of a task `<ID>` (its id in capitals) - its words, its kind's (Strings.key_of), the teacher's note on it
## (§8н.3: his observation of the house, shown over the task) and its page of lore.
const TEXT_KEY := "TASK_%s_TEXT"
const KIND_TEXTS := &"TASK_KIND"
const NOTE_KEY := "TASK_NOTE_%s"
const LORE_TITLE_KEY := "LORE_%s_TITLE"
const LORE_TEXT_KEY := "LORE_%s_TEXT"

static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


# --- the notebook (static) ----------------------------------------------------------

## The pages: {bought, sellable, total} (§8л: 2 sold now of 5).
static func pages() -> Dictionary:
	return {"bought": mini(MetaStore.steps(&"notebook"), PAGES_ALL), "sellable": PAGES_SOLD, "total": PAGES_ALL}


static func task(id: StringName) -> Dictionary:
	for row in TASKS:
		if row["id"] == id:
			return row
	return {}


## The tasks of the pages bought, in order: {id, page, kind, text, note, perk,
## perk_id, state}; `note` the teacher's observation over it (note_of), `perk`
## its title ("" for none), `state` &"active", &"done" or &"queued" (§8л.12: up to
## `notebook/active` undone ones active, in order).
static func tasks() -> Array[Dictionary]:
	var bought := int(pages()["bought"])
	var done := MetaStore.tasks_done()
	var active := active_ids()
	var out: Array[Dictionary] = []
	for row in TASKS:
		if int(row["page"]) > bought:
			continue
		var id: StringName = row["id"]
		var perk: StringName = row["perk"]
		var kind: StringName = row["kind"]
		out.append({
			"id": id, "page": row["page"], "kind": Strings.word(Strings.key_of(KIND_TEXTS, kind)), "text": text_of(id), "note": note_of(id),
			"perk": Strings.of(SWAP_LINE) if SWAP_TESTS.has(id) else perk_title(perk), "perk_id": perk,
			"state": &"done" if done.has(id) else (&"active" if active.has(id) else &"queued"),
		})
	return out


## The ids of the tasks active now (the pause, the teacher's screen); none in a run on
## a preset (§8яс.24, §8яс.24а: its notebook is the preset's, the save's tasks untouched).
static func active_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if MetaStore.preset_on():
		return out
	var bought := int(pages()["bought"])
	var done := MetaStore.tasks_done()
	var most := maxi(roundi(tuned(&"notebook/active")), 0)
	for row in TASKS:
		if out.size() >= most:
			break
		if int(row["page"]) <= bought and not done.has(row["id"]):
			out.append(row["id"])
	return out


## The active tasks as tasks() gives them.
static func active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in tasks():
		if row["state"] == &"active":
			out.append(row)
	return out


## The lore pages, one a task of pages 1-2: {id, open, title, text}; open once
## the task is done. Their words the strings table's (LORE_<ID>_TITLE, _TEXT).
static func lore() -> Array[Dictionary]:
	var done := MetaStore.tasks_done()
	var out: Array[Dictionary] = []
	for row in TASKS:
		var id: StringName = row["id"]
		var upper := String(id).to_upper()
		out.append({
			"id": id, "open": done.has(id),
			"title": Strings.of(StringName(LORE_TITLE_KEY % upper)),
			"text": Strings.of(StringName(LORE_TEXT_KEY % upper)),
		})
	return out


## What task `id` asks (TASK_<ID>_TEXT).
static func text_of(id: StringName) -> String:
	return Strings.word(StringName(TEXT_KEY % String(id).to_upper()))


## The teacher's note on task `id` (TASK_NOTE_<ID>); "" for none.
static func note_of(id: StringName) -> String:
	return Strings.word(StringName(NOTE_KEY % String(id).to_upper()))


## The teacher's perks open now (their tasks done), in the order of the
## tasks; none while what is bought does not act (`meta/enabled` 0, §8л.8).
static func perks_open() -> Array[StringName]:
	var out: Array[StringName] = []
	if not MetaPerks.acts():
		return out
	var done := MetaStore.tasks_done()
	for row in TASKS:
		var perk: StringName = row["perk"]
		if perk != &"" and done.has(row["id"]):
			out.append(perk)
	return out


## The swaps in a rest room a run the notebook gives - +1 a test of
## SWAP_TESTS done (all of them with «средняя прокачка», §8яс.24); none while what is
## bought does not act.
static func swap_bonus() -> int:
	if not MetaPerks.acts():
		return 0
	if MetaStore.preset_on():
		return SWAP_TESTS.size()
	var done := MetaStore.tasks_done()
	return SWAP_TESTS.filter(func(id: StringName) -> bool: return done.has(id)).size()


static func is_perk(id: StringName) -> bool:
	return PERKS.has(id)


static func perk_title(id: StringName) -> String:
	return Strings.word(Strings.key_of(CardTable.TEXTS, id, "TITLE")) if PERKS.has(id) else ""


static func perk_line(id: StringName) -> String:
	return Strings.word(Strings.key_of(CardTable.TEXTS, id, "LINE")) if PERKS.has(id) else ""
