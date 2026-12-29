## The run's summary out of its RunLog record: preset and seed, outcome and seconds of each tier, each boss's
## room, where and by what he died, the top damage by who, decrees, upgrades, augments and chambers; its own file
## and a line of runs.csv per run, written through RunLog's end; headless none without a folder.
extends TestCase

const SUMMARY := preload("res://run/run_summary.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
const PRESETS := preload("res://run/meta_presets.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")

var _dir: String = ""
var _log_dir: String = ""


## What the run director is to the log (test_run_log's, the few signals it needs).
class DirectorStub:
	extends "res://run/run_live.gd"

	signal run_ended(summary: RunSummary)
	signal restart_requested(run_seed: int)

	func summary() -> RunSummary:
		return Contracts.summary({"victory": false, "level": run.level, "room": run.room, "rooms": 6, "seed": run.run_seed, "killer": "creep", "time_sec": 5.0, "kills": 0, "scrap": 0, "rest_taken": 0})


func cleanup() -> void:
	SUMMARY.directory = ""
	if FileAccess.file_exists(PRESETS.backup_path()):
		DirAccess.remove_absolute(PRESETS.backup_path())
	for dir in [_dir, _log_dir]:
		if dir != "" and DirAccess.dir_exists_absolute(dir):
			for file in DirAccess.get_files_at(dir):
				DirAccess.remove_absolute(dir.path_join(file))
			DirAccess.remove_absolute(dir)
	super()


func _folder(name: String) -> String:
	return OS.get_temp_dir().path_join("vysotka_%s_%d" % [name, Time.get_ticks_usec()])


## A run's record as RunLog writes it: tier 1 won over the Trio, tier 2 lost to
## the Brigade's chain in its room.
static func _record(run_seed: int, started: String) -> Dictionary:
	return {
		"header": {"started_at": started, "seed": run_seed, "meta_preset": "50", "meta_bought": {"health": 2}},
		"rooms": [
			{"tier": 1, "tier_room": 1, "tier_type": "skirmish", "decree": ""},
			{"tier": 1, "tier_room": 3, "tier_type": "fight", "decree": "capital"},
			{"tier": 1, "tier_room": 9, "tier_type": "boss", "hp_enter": 80.0, "psychosis_enter": 35.0, "duration_sec": 95.5, "finished": true},
			{"tier": 2, "tier_room": 4, "tier_type": "horde", "decree": "flood"},
			{"tier": 2, "tier_room": 10, "tier_type": "boss", "hp_enter": 60.0, "psychosis_enter": 50.0, "duration_sec": 40.0, "finished": true},
		],
		"tier": {
			"choices": [{"kind": "upgrade", "taken": "fists_1"}, {"kind": "upgrade", "taken": ""}, {"kind": "augment", "taken": "slowtime"}],
			"chambers": ["wave", "slowtime"],
			"hp_exit": {"1": 72.5},
		},
		"events": [
			{"type": "door", "hp": 90.0},
			{"type": "death", "tier": 2, "tier_room": 10, "tier_type": "boss", "wave": 2, "killer": "brigade", "attack": "brigade_chain"},
		],
		"result": {
			"outcome": "death", "tier": 2, "room": 10, "run_time_sec": 400.0, "tier_sec": {"1": 250.0, "2": 150.0},
			"stats": {"damage_total": 300.0, "who": [
				{"who": "creep", "name": "Крип", "damage": 120.0, "attacks": [{"how": "lunge", "damage": 100.0}, {"how": "bite", "damage": 15.0}, {"how": "x", "damage": 5.0}]},
				{"who": "brigade", "name": "Бригада", "damage": 90.0, "attacks": [{"how": "chain", "damage": 90.0}]},
				{"who": "shooter", "name": "Стрелок", "damage": 60.0, "attacks": []},
				{"who": "brute", "name": "Громила", "damage": 30.0, "attacks": []},
			]},
		},
	}


func test_the_summary_of_a_record() -> bool:
	var summary: Dictionary = SUMMARY.of(_record(990099, "2026-12-10T05:00:00"))
	check_eq(summary["meta_preset"], "50", "36.1б the meta's preset")
	check_eq(int(summary["seed"]), 990099, "the seed")
	check_eq(summary["outcome"], "death", "the outcome")
	check_eq(summary["tier_sec"], {"1": 250.0, "2": 150.0}, "the seconds of each tier")
	check_eq(summary["tier_hp_exit"], {"1": 72.5}, "§8в.17 the health he left each tier with (tier 2 he died on: none)")
	var bosses: Array = summary["bosses"]
	check_eq(bosses.size(), 2, "36.1б each boss's room")
	if bosses.size() == 2:
		check_eq(bosses[0], {"tier": 1, "boss": "trio", "hp_enter": 80.0, "psychosis_enter": 35.0, "fight_sec": 95.5, "won": true}, "the Trio: health and psychosis coming in, the fight, won")
		check_eq(bosses[1]["boss"], "brigade", "the Brigade")
		check_eq(bosses[1]["won"], false, "lost: he died there, and his death ended the room")
	check_eq(summary["death"], {"tier": 2, "room": 10, "type": "boss", "wave": 2, "killer": "brigade", "attack": "brigade_chain"}, "36.1б where and by what he died")
	var top: Array = summary["damage_top"]
	check_eq(top.size(), 3, "the damage to him: the top three by who")
	if not top.is_empty():
		check_eq(top[0]["who"], "creep", "the worst first")
		check_eq((top[0]["attacks"] as Array).size(), 2, "two attacks each at most")
	check_eq(summary["decrees"], ["1.3 capital", "2.4 flood"], "36.1б the decrees of its rooms")
	check_eq(summary["upgrades"], ["fists_1"], "the upgrades taken")
	check_eq(summary["augments"], ["slowtime"], "the augments taken")
	check_eq(summary["chambers"], ["wave", "slowtime"], "the chambers as it ended")
	var alive := _record(1, "2026-12-10T06:00:00")
	alive["result"]["outcome"] = "victory"
	check((SUMMARY.of(alive)["death"] as Dictionary).is_empty(), "won: no death")
	check_eq(SUMMARY.of(alive)["bosses"][1]["won"], true, "the run won in the last boss's room: he fell")
	return true


## The room's own word goes first: the boss fell and the run ended before he left; he left by a cheat's way, the boss alive.
func test_a_boss_is_won_when_he_fell() -> bool:
	var record := _record(3, "2026-12-29T15:00:00")
	record["rooms"][2]["boss_won"] = false
	record["rooms"][4]["boss_won"] = true
	var won: Array = (SUMMARY.of(record)["bosses"] as Array).map(func(boss: Dictionary) -> bool: return boss["won"])
	check_eq(won, [false, true], "by who fell, not by which room was the last")
	return true


func test_two_runs_two_files_two_lines() -> bool:
	_dir = _folder("runs")
	SUMMARY.directory = _dir
	var first: String = SUMMARY.write(_record(11, "2026-12-10T05:00:00"))
	var second: String = SUMMARY.write(_record(22, "2026-12-10T05:10:00"))
	check(FileAccess.file_exists(first) and FileAccess.file_exists(second) and first != second, "36.1б a file a run: %s, %s" % [first.get_file(), second.get_file()])
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(first))
	check(parsed is Dictionary and int((parsed as Dictionary).get("seed", 0)) == 11, "its file the summary")
	var text := FileAccess.get_file_as_string(_dir.path_join(SUMMARY.CSV))
	var lines := text.strip_edges().split("\n")
	check_eq(lines.size(), 3, "36.1б runs.csv: its header and a line a run")
	if lines.size() == 3:
		check_eq(lines[0].trim_prefix("﻿"), SUMMARY.csv_header(), "its columns")
		for line in [lines[1], lines[2]]:
			check(line.begins_with("2026-12-10T05:") and line.contains(",50,"), "a run's line: its start, its preset (%s)" % line.left(40))
		check(lines[1].contains(",11,") and lines[2].contains(",22,"), "each run's seed")
		check(lines[1].contains("2.10 boss w2") and lines[1].contains("brigade brigade_chain"), "where and by what he died")
		check(lines[1].contains("\"creep 120 (lunge 100, bite 15); brigade 90 (chain 90); shooter 60 ()\""), "the damage's top, quoted: %s" % lines[1])
		check(lines[1].ends_with(",72.5,,,"), "§8в.17 the health each tier was left with - tier 1's, the rest none: %s" % lines[1].right(30))
	SUMMARY.directory = ""
	check_eq(SUMMARY.folder(), "", "headless, no folder: none written")
	return true


func test_through_the_run_log() -> bool:
	_dir = _folder("runs")
	_log_dir = _folder("run_log")
	SUMMARY.directory = _dir
	PRESETS.apply(100)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var controller := DrumController.new()
	add_node(controller)
	var director := DirectorStub.new()
	director.run = RunState.start(4242)
	add_node(director)
	var run_log := RunLog.new()
	run_log.directory = _log_dir
	add_node(run_log)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	controller.setup(rng)
	run_log.setup(director, controller, player)
	director.run.level = 1
	director.run.room = 1
	director.room_started.emit(Contracts.room({"level": 1, "room": 1, "rooms": 6, "levels": 2, "fight": true, "kind": &"fight", "choice": false, "layout": &"open", "waves": 2}))
	await physics_frames(2)
	var record: Dictionary = run_log.snapshot()
	check_eq(str(record["header"].get("meta_preset", "")), "100", "36.1б the log's header: the meta's preset")
	check_eq(int((record["header"].get("meta_bought", {}) as Dictionary).get("health", 0)), int(MetaPerks.DEFS[&"health"][2]), "and what is bought")
	check((record["rooms"] as Array).size() == 1 and (record["rooms"][0] as Dictionary).has("psychosis_enter"), "36.1б a room's psychosis coming in")
	director.run_ended.emit(director.summary())
	var files := DirAccess.get_files_at(_dir)
	var jsons := Array(files).filter(func(file: String) -> bool: return file.ends_with(".json"))
	check_eq(jsons.size(), 1, "36.1б the run ended: its summary's file")
	var lines := FileAccess.get_file_as_string(_dir.path_join(SUMMARY.CSV)).strip_edges().split("\n")
	check_eq(lines.size(), 2, "and its line of runs.csv")
	if lines.size() == 2:
		check(lines[1].contains(",100,4242,death,"), "the preset, the seed, the outcome: %s" % lines[1].left(60))
	run_log.free()
	PRESETS.restore()
	return true
