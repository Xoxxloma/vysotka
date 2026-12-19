## Task 36.1а (the author's tasks/36.md: «Мета 0 / 50 / 100 %» одной кнопкой; «Сброс» -
## вернуть сохранённое): F1's presets of the shelter's purchases (MetaPerks) - laid
## in the meta file with no scrap paid for them (the scrap, the tasks, the tier as
## they were), acting from the shelter's door as any purchase (begin_run).
## - 0: nothing bought; 100: every step of every row made and sold now (DEFS:
##   made, its steps sold); 50: of those steps in the order a player buys them
##   (the tier a row opens on, then the price, then the shelter's rows' order)
##   as many as half of their prices in all pays for (steps_of).
## - The first preset keeps the meta file as it was, byte for byte, beside it
##   (backup_path(); none there - a «no file» mark); a second keeps that one; restore()
##   puts it back as it was and takes the copy away - the author's save is never
##   lost, a launch between them too.
## - name_now(): "0", "50", "100" when the purchases are those of a preset, CUSTOM
##   else (the run log's header, the run's summary).
## No class_name (load it by its path).
extends RefCounted

const PRESETS: Array[int] = [0, 50, 100]
const CUSTOM := "свой"
## Rules §8яс.24 (task 63.2б; the author: «начинаем ... с какой то средней прокачки
## чтобы не умирать сразу»; the lead: one for the four styles): a run of one style
## buys these, not the save's (MetaStore.lay_preset) - tier 1's rows at about half
## their steps, the hero's survival higher, each style's module open; no notebook
## (no teacher's task counts in such a run), of tier 2 only «Вторая попытка» 1 (task
## 80.2, the author: «на счет того чтобы в средней давать вторую жизнь - окей»: one
## life, standing up with 25 %). 3590 scrap at the prices of the rules (63.2б's 3270,
## «Здоровье» 4 at 80.3's 335 in place of 425, 410 for the life).
const STYLE_RUN: Dictionary = {
	&"health": 4, &"rest": 2, &"guard": 2, &"stabilizer": 2,
	&"armor": 2, &"fists": 2, &"drive": 2, &"cock": 2, &"long_dash": 1, &"booster": 2, &"aim": 2,
	&"calibration": 2, &"clock": 2, &"servo": 2, &"pneumo": 1,
	&"mod_arson": 1, &"mod_decoy": 1, &"mod_chain": 1, &"mod_white_noise": 1,
	&"second_wind": 1,
}
## Its name in the run log's header (meta_preset).
const STYLE_RUN_NAME := "средняя"
## Rules §8яс.24а (task 82; the author: «дай мне просто прокачку после примерно 15
## забегов»): the purchases of a player of about 15 runs who has won the Trio and the
## Brigade (the author's save: 6226 scrap by his 14th run) - a general run takes them,
## not the save's, with `meta/start_preset` 15 (MetaStore.lay_preset, as STYLE_RUN).
## One entry a step, in the order bought: the rows of tier 1 first (the notebook's two
## pages, «Разведка путей», the four modules, then the critic's greedy buyer by power a
## scrap - .logs/critic/t80/progression80.py buy(), .logs/game-developer/t82/runs15.py),
## then tier 2's in the same order, «Вторая попытка» 1 and «Переброс» 1 last; no row
## of tier 3 fits. 6180 scrap at the prices of the rules (task 80.3).
const RUNS_15: Array[StringName] = [
	&"notebook", &"notebook", &"scouting", &"mod_arson", &"mod_decoy", &"mod_chain", &"mod_white_noise",
	&"rest", &"armor", &"rest", &"fists", &"aim", &"guard", &"booster", &"drive", &"servo", &"rest",
	&"calibration", &"servo", &"fists", &"clock", &"guard", &"armor", &"aim", &"long_dash", &"booster",
	&"clock", &"health", &"pneumo", &"cock", &"drive", &"long_dash", &"guard", &"health", &"armor",
	&"servo", &"fists", &"pneumo", &"aim", &"calibration", &"drive", &"health",
	&"feed", &"feed", &"blat", &"mod_casing", &"second_wind", &"reroll",
]
const RUNS_15_NAME := "15 забегов"
## `meta/start_preset`'s value that lays RUNS_15 (0: none, the save's purchases).
const RUNS_15_KNOB := 15
## The stages such a run fixes at the door (§8яс.24а): the cards' 3 (the 15th run
## opens it, §8яь.5), the house's 2 (the Trio and the Brigade won, §8яю.2).
const RUNS_15_STAGE := 3
const RUNS_15_HOUSE_STAGE := 2
## The copy of the meta file before the first preset, beside it: meta.cfg's
## meta_preset_backup.cfg (a test's meta file its own copy).
const BACKUP_SUFFIX := "_preset_backup.cfg"
## The copy's content when there was no meta file before (a launch of a new game).
const NO_FILE := "; no meta file\n"


## Every step `percent` buys, in the order bought: [id, step, price] each.
static func steps_of(percent: int) -> Array:
	var all := _all_steps()
	if percent >= 100:
		return all
	if percent <= 0:
		return []
	var total := 0
	for entry: Array in all:
		total += int(entry[2])
	var budget := float(total) * float(percent) / 100.0
	var out: Array = []
	var spent := 0
	for entry: Array in all:
		if float(spent + int(entry[2])) > budget:
			break
		spent += int(entry[2])
		out.append(entry)
	return out


## Lays `percent`'s purchases (0, 50, 100) in the meta file: the copy of the file
## as it was kept first (once, till restore()). The steps laid.
static func apply(percent: int) -> int:
	_keep_backup()
	var entries := steps_of(percent)
	MetaStore.set_purchases(entries)
	Events.meta_changed.emit()
	return entries.size()


## The meta file as it was before the first preset, byte for byte; the copy
## gone. False with no copy (nothing to restore).
static func restore() -> bool:
	var copy := backup_path()
	if not FileAccess.file_exists(copy):
		return false
	var bytes := FileAccess.get_file_as_bytes(copy)
	if bytes.get_string_from_utf8() == NO_FILE:
		if FileAccess.file_exists(MetaStore.file()):
			DirAccess.remove_absolute(MetaStore.file())
	else:
		var file := FileAccess.open(MetaStore.file(), FileAccess.WRITE)
		if file == null:
			push_error("MetaPresets: cannot write %s" % MetaStore.file())
			return false
		file.store_buffer(bytes)
		file.close()
	DirAccess.remove_absolute(copy)
	MetaStore.forget()
	Events.meta_changed.emit()
	return true


## True while a copy waits to be restored.
static func has_backup() -> bool:
	return FileAccess.file_exists(backup_path())


static func backup_path() -> String:
	return MetaStore.file().get_basename() + BACKUP_SUFFIX


## "0", "50", "100" when what is bought is that preset's; CUSTOM else; in a run on a
## preset its name: RUNS_15_NAME (§8яс.24а), STYLE_RUN_NAME (a run of one style).
static func name_now() -> String:
	var now := MetaStore.all_steps()
	if MetaStore.preset_on():
		return RUNS_15_NAME if now == runs_15() else STYLE_RUN_NAME
	for percent in PRESETS:
		var wanted: Dictionary[StringName, int] = {}
		for entry: Array in steps_of(percent):
			wanted[StringName(entry[0])] = int(entry[1])
		if wanted == now:
			return str(percent)
	return CUSTOM


## RUNS_15 as purchases: id -> steps.
static func runs_15() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for id: StringName in RUNS_15:
		out[id] = int(out.get(id, 0)) + 1
	return out


## `meta/start_preset` (§8яс.24а): RUNS_15_KNOB lays RUNS_15 on a general run; 0 none.
static func start_preset() -> int:
	return roundi(MetaPerks.tuned(MetaPerks.START_PRESET))


## The purchases `run` takes at the shelter's door in place of the save's ({} none -
## the save's): a run of one style STYLE_RUN (§8яс.24), a general one RUNS_15 with
## `meta/start_preset` 15 (§8яс.24а).
static func preset_for(run: RunState) -> Dictionary:
	if run == null:
		return {}
	if run.style_only != &"":
		return STYLE_RUN
	if start_preset() == RUNS_15_KNOB:
		return runs_15()
	return {}


## The stages [cards', house's] `run` fixes at its door on RUNS_15; [] - the usual
## (CardLevels.begin_run: the save's, a run of one style its own).
static func stages_for(run: RunState) -> Array[int]:
	if run != null and run.style_only == &"" and start_preset() == RUNS_15_KNOB:
		return [RUNS_15_STAGE, RUNS_15_HOUSE_STAGE]
	return []


## What is bought now for a record: id -> steps (String keys).
static func bought_record() -> Dictionary:
	var out := {}
	for id: StringName in MetaStore.all_steps():
		out[String(id)] = MetaStore.steps(id)
	return out


## Every step of every row made and sold now, in the order a player buys them:
## the tier the row opens on (MetaPerks.opens_on: its knob meta/<id>/tier where it
## has one - task 80.2), the price, the rows' order (ROWS: doctor, engineer,
## teacher, each in its table's order); a row's steps one after another.
static func _all_steps() -> Array:
	var order: Array[StringName] = []
	for who: StringName in MetaPerks.ROWS:
		for id: StringName in MetaPerks.ROWS[who]:
			order.append(id)
	var all: Array = []
	for id in order:
		var def: Array = MetaPerks.DEFS[id]
		if not bool(def[5]):
			continue
		for step in range(1, int(def[3]) + 1):
			all.append([String(id), step, MetaPerks.price_of(id, step), MetaPerks.opens_on(id), order.find(id)])
	all.sort_custom(func(a: Array, b: Array) -> bool:
		if a[3] != b[3]:
			return a[3] < b[3]
		if a[2] != b[2]:
			return a[2] < b[2]
		if a[4] != b[4]:
			return a[4] < b[4]
		return a[1] < b[1])
	var out: Array = []
	var done: Dictionary = {}
	# A row's step n+1 never before its step n (a dearer first step of a row
	# sorted after a cheaper second one of the same row cannot be: prices rise).
	for entry: Array in all:
		var id := String(entry[0])
		if int(done.get(id, 0)) + 1 != int(entry[1]):
			continue
		done[id] = int(entry[1])
		out.append([id, int(entry[1]), int(entry[2])])
	return out


static func _keep_backup() -> void:
	var copy := backup_path()
	if FileAccess.file_exists(copy):
		return
	var file := FileAccess.open(copy, FileAccess.WRITE)
	if file == null:
		push_error("MetaPresets: cannot keep %s" % copy)
		return
	if FileAccess.file_exists(MetaStore.file()):
		file.store_buffer(FileAccess.get_file_as_bytes(MetaStore.file()))
	else:
		file.store_string(NO_FILE)
	file.close()
