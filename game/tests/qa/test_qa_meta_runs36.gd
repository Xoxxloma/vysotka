## Acceptance, task 36.1 (the author's tasks/36.md; docs/tasks/36_plan.md; game-developer-3's 8f3b42a9):
##   36.1a - F1's «Мета 0 / 50 / 100 %» lays the shelter's purchases with no buying by hand: 0 nothing bought,
##     100 everything, 50 half the tree's price in the order of buying; «Сброс» gives back what was there before
##     the presets, byte for byte; the author's save never lost, no scrap paid.
##   36.1b - the run's summary: a short file a run in user://runs/ and a line of runs.csv a run - the meta's
##     preset, the seed, where and by what he died, the damage to him, ...; two runs - two lines.
## Read by game-developer-3's run/meta_presets.gd (apply, restore, name_now) and run/run_summary.gd (its folder
## for a test, its CSV's columns), MetaStore's steps and file. Runs played in the game: started, the hero killed
## by a creep's blow, the run's end written.
extends "res://tests/qa/qa_base.gd"

const PRESETS := preload("res://run/meta_presets.gd")
const SUMMARY := preload("res://run/run_summary.gd")
var META_PATH: String = qa_meta_path("meta36")


## A save of one's own (a step and some scrap); 0 - nothing bought, 100 - every row at its steps, 50 - at most
## half the tree's price and short of it by less than one step; the scrap never paid; «Сброс» - the file back
## byte for byte, the presets' name «свой» again.
func test_the_presets_and_the_way_back() -> bool:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.add_scrap(77)
	MetaStore.set_steps(&"health", 1)
	var before := FileAccess.get_file_as_bytes(MetaStore.file())
	check(not before.is_empty(), "control: a save of one's own written")
	check_eq(PRESETS.name_now(), PRESETS.CUSTOM, "36.1a one's own purchases: «свой»")
	PRESETS.apply(0)
	var none := MetaStore.all_steps().values().all(func(steps: int) -> bool: return steps == 0)
	check(none, "36.1a «Мета 0 %%»: nothing bought: %s" % [MetaStore.all_steps()])
	check_eq(PRESETS.name_now(), "0", "36.1a its name «0»")
	PRESETS.apply(100)
	var full := true
	for id: StringName in _sold():
		full = full and MetaStore.steps(id) == int(MetaPerks.DEFS[id][3])
	check(full, "36.1a «Мета 100 %%»: every row at its steps: %s" % [MetaStore.all_steps()])
	PRESETS.apply(50)
	var total := 0
	var dearest := 0
	for id: StringName in _sold():
		for step in range(1, int(MetaPerks.DEFS[id][3]) + 1):
			total += MetaPerks.price_of(id, step)
			dearest = maxi(dearest, MetaPerks.price_of(id, step))
	var paid := 0
	for id: StringName in _sold():
		for step in range(1, MetaStore.steps(id) + 1):
			paid += MetaPerks.price_of(id, step)
	check(paid * 2 <= total and (total - paid * 2) < dearest * 2, "36.1a «Мета 50 %%»: half the tree's price %d - bought for %d" % [total, paid])
	check_eq(MetaStore.scrap(), 77, "36.1a no scrap paid by the presets")
	check(PRESETS.restore(), "control: «Сброс» had a copy to give back")
	check_eq(FileAccess.get_file_as_bytes(MetaStore.file()), before, "36.1a «Сброс»: the save back byte for byte")
	check_eq(PRESETS.name_now(), PRESETS.CUSTOM, "36.1a then «свой» again")
	check(not PRESETS.has_backup(), "36.1a the copy gone once given back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""
	return true


## Two runs played to the hero's death (a creep's blow): two files of the summary, runs.csv a header and two
## lines - each with its seed, the meta's preset, where and by what he died, the damage to him.
func test_two_runs_two_lines() -> bool:
	var dir := ProjectSettings.globalize_path("user://qa_runs36_%d" % OS.get_process_id())
	_wipe(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	SUMMARY.directory = dir
	for run_seed: int in [36101, 36102]:
		await start_main(run_seed, {&"run/structure": 1.0, &"wave/spawn_telegraph": 0.0})
		no_hit_stop()
		await stage()
		var creep := spawn(&"creep", player.global_position + Vector3.RIGHT * 1.2)
		await physics_frames(3)
		player.hurtbox.take_hit(HitInfo.make(player.health.max_hp * 10.0, HitInfo.KIND_MELEE, creep, Vector3.LEFT))
		var until := clock.now + 5.0
		var files := 0
		while files < (1 if run_seed == 36101 else 2) and clock.now < until:
			await physics_frames(1)
			files = Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".json")).size()
		check(files >= (1 if run_seed == 36101 else 2), "36.1b the run's end (seed %d): its summary's file" % run_seed)
		await finish()
	var text := FileAccess.get_file_as_string(dir.path_join(SUMMARY.CSV))
	var lines := Array(text.strip_edges().split("\n")).filter(func(l: String) -> bool: return not l.strip_edges().is_empty())
	check_eq(lines.size(), 3, "36.1b runs.csv: its header and a line a run")
	if lines.size() == 3:
		var header: Array = Array(String(lines[0]).trim_prefix("﻿").split(","))
		for column: String in ["meta_preset", "seed", "death_where", "death_by", "damage_total", "decrees", "upgrades", "chambers", "tier1_sec", "boss1_hp", "boss1_psychosis", "boss1_sec"]:
			check(header.has(column), "36.1b runs.csv has %s" % column)
		for n in 2:
			var row: String = lines[n + 1]
			check(row.contains(str(36101 + n)), "36.1b a line a run: seed %d in «%s»" % [36101 + n, row.left(120)])
			check(row.contains("creep"), "36.1b where and by what he died - by a creep: «%s»" % row.left(160))
	SUMMARY.directory = ""
	_wipe(dir)
	return true


## The rows made and sold now (MetaPerks.DEFS, its last field).
static func _sold() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in MetaPerks.DEFS:
		if bool(MetaPerks.DEFS[id][-1]):
			out.append(id)
	return out


static func _wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
