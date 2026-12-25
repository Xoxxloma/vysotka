## F1's presets of the shelter's purchases (MetaPerks) «Мета 0 / 50 / 100 %» and «Сброс»: laid in
## the meta file with no scrap paid, acting from the shelter's door as any purchase; and the
## start presets of §8яс.24, §8яс.24а. No class_name (load it by its path).
extends RefCounted

const ALARM := preload("res://run/alarm.gd")
const PRESETS: Array[int] = [0, 50, 100]
const CUSTOM := "свой"
## Rules §8яс.24: a run of one style buys these, not the save's (MetaStore.lay_preset), one set
## for the four styles - tier 1's rows at about half their steps, the hero's survival higher,
## each style's module open; no notebook (no teacher's task counts in such a run); of tier 2
## only «Вторая попытка» 1 (one life, standing up with 25 %). 3570 scrap at the rules' prices.
const STYLE_RUN: Dictionary = {
	&"health": 4, &"rest": 2, &"guard": 2, &"stabilizer": 2,
	&"armor": 2, &"fists": 2, &"drive": 2, &"cock": 2, &"long_dash": 1, &"booster": 2, &"aim": 2,
	&"calibration": 2, &"clock": 2, &"servo": 2, &"pneumo": 1,
	&"mod_arson": 1, &"mod_decoy": 1, &"mod_chain": 1, &"mod_white_noise": 1,
	&"second_wind": 1,
}
## Its name in the run log's header (meta_preset).
const STYLE_RUN_NAME := "средняя"
## Rules §8яс.24а: the purchases of a player of about 15 runs who has won the Trio and the
## Brigade - a general run takes them, not the save's, with `meta/start_preset` 15
## (MetaStore.lay_preset, as STYLE_RUN). One entry a step, in the order bought: the rows of
## tier 1 first (the notebook's two pages, «Разведка путей», the four modules, then a greedy
## buyer by power a scrap), then tier 2's in the same order, «Вторая попытка» 1 and «Переброс» 1
## last; no row of tier 3 fits. 6160 scrap at the prices of the rules.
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
## The cards' stage such a run fixes at the door (§8яс.24а): 3, the 15th run opens it (§8яь.5).
const RUNS_15_STAGE := 3
## The tiers' alarms by tier a run on a preset fixes at the door (§8яю.2), a run of one style too.
const ALARMS: Array[int] = [2, 1, 0, 0]
## The copy of the meta file before the first preset, beside it: meta.cfg's
## meta_preset_backup.cfg (a test's meta file its own copy).
const BACKUP_SUFFIX := "_preset_backup.cfg"
## The copy's content when there was no meta file before (a launch of a new game).
const NO_FILE := "; no meta file\n"


## Every step `percent` buys, in the order bought: [id, step, price] each. 0 nothing; 100 every
## step of every row made and sold now; 50 as many of them, in the order a player buys them
## (the row's tier, the price, the rows' order), as half of their prices in all pays for.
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
## as it was kept first (once, till restore()). The steps laid. The first preset keeps the
## meta file byte for byte beside it (no file - a «no file» mark), a second keeps that one:
## the player's save is never lost, a launch between them too.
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


## The cards' stage `run` fixes at its door on RUNS_15; -1 - the usual (CardLevels.begin_run: the save's, a run of
## one style its own).
static func stage_for(run: RunState) -> int:
	if run != null and run.style_only == &"" and start_preset() == RUNS_15_KNOB:
		return RUNS_15_STAGE
	return -1


## §8яю.2: `run` at the shelter's door - whether it counts (a preset's, a forced alarm's never), its tiers' alarms fixed:
## a preset's ALARMS, else the save's. The door's plate asks it of the run ahead.
static func fix_alarms(run: RunState) -> void:
	var of_save := preset_for(run).is_empty()
	run.writes_progress = of_save and not ALARM.forced()
	var levels: Array[int] = []
	if not of_save:
		levels = ALARMS
	ALARM.begin_run(run, levels)


## What is bought now for a record: id -> steps (String keys).
static func bought_record() -> Dictionary:
	var out := {}
	for id: StringName in MetaStore.all_steps():
		out[String(id)] = MetaStore.steps(id)
	return out


## Every step of every row made and sold now, in the order a player buys them:
## the tier the row opens on (MetaPerks.opens_on: its knob meta/<id>/tier where it
## has one), the price, the rows' order (ROWS: doctor, engineer,
## teacher, each in its table's order); a row's steps one after another.
static func _all_steps() -> Array:
	var order: Array[StringName] = []
	for who: StringName in MetaPerks.ROWS:
		for id: StringName in MetaPerks.ROWS[who]:
			order.append(id)
	var all: Array = []
	for id in order:
		var def: Array = MetaPerks.DEFS[id]
		if not bool(def[4]):
			continue
		for step in range(1, int(def[2]) + 1):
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
