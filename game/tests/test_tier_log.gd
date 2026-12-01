## Task 6, the playtest record of the tier (the lead's list): the run log's
## "tier" and PlaytestExport's tier summary - the tier's time and each room's
## type, the player's path and where its place came from (R-36); the forks
## (offered, taken); the rewards (offered, taken); the scrap of the run and the
## meta file; the modules (dropped, picked, seconds from the drop to E, the
## seconds of the choice before the boss and what was chosen); the death (room,
## type, wave); the boss (time, damage to the hero by personality, changes).
## And the CSV tool's columns for them.
extends TestCase

const SOURCE := &"test_tier_log"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const BossStub := preload("res://tests/stubs/stub_seeded_boss.gd")
const META := "user://test_tier_log_meta.cfg"

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _drum: DrumController
var _log: RunLog


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func _build() -> void:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 1.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: BossStub.make_boss_scene()}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter"]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_log = RunLog.new()
	add_node(_log)
	_log.setup(_director, _drum, _player, _waves)
	_director.begin(7070)
	await physics_frames(3)


func _enter(type: StringName, path: StringName = &"") -> void:
	var plan := _director.run.tier
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	if path != &"":
		_director.run.path = path
	_director.call(&"_start_tier_room")
	await physics_frames(3)


func _clear() -> void:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			if not enemy.has_method(&"seed_with"):
				(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)


func test_the_record_of_a_tier() -> bool:
	await _build()
	# A fight on the stairs, cleared: its choice of three, one taken; the fork after it.
	var plan := _director.run.tier
	var fork_room := -1
	for room in range(1, plan.size() + 1):
		if plan.rooms[room - 1]["fork_after"] and plan.type_of(room) == TierPlan.FIGHT:
			fork_room = room
	if fork_room < 0:
		for room in range(1, plan.size() + 1):
			if plan.rooms[room - 1]["fork_after"] and TierPlan.FIGHTING.has(plan.type_of(room)):
				fork_room = room
				break
	_director.run.room = fork_room
	_director.run.path = TierPlan.STAIRS
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	await _clear()
	var rewards := _director.get_rewards()
	var offered_count := rewards.size()
	var taken_kind := &""
	if not rewards.is_empty():
		taken_kind = rewards[0].reward
		rewards[0].taken.emit(rewards[0])
	for door in _arena.get_doors():
		if door.is_open() and door.kind == TierPlan.VENT:
			door.entered.emit(TierPlan.VENT)
	await physics_frames(3)
	# An elite room: its module dropped, picked up 1 s on.
	await _enter(TierPlan.ELITE)
	var picked := &""
	for step in 900:
		if not _director.get_pickups().is_empty() or _director.state != RunDirector.State.FIGHT:
			break
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	await _clear()
	await seconds(1.0)
	if not _director.get_pickups().is_empty():
		var pickup := _director.get_pickups()[0]
		picked = pickup.module_id
		pickup.picked.emit(pickup)
	# The rest before the boss: the choice open a moment, the module put in.
	await _enter(TierPlan.REST_BOSS)
	var chamber := -1
	for index in _drum.drum.chamber_count():
		if picked != &"" and _drum.can_install(index, picked):
			chamber = index
			break
	OS.delay_msec(200)
	_director.install_carried(picked, chamber)
	await physics_frames(2)
	# The boss: two blows as the cook, a change, one as the cleaner, her fall.
	await _enter(TierPlan.BOSS)
	await physics_frames(5)
	var boss: Node3D = null
	for enemy in _waves.get_enemies():
		if enemy.has_method(&"seed_with"):
			boss = enemy
	check(boss != null, "control: the boss's stand-in came")
	if boss != null:
		Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_MELEE, boss))
		Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_MELEE, boss))
		boss.call(&"change_persona", &"cleaner")
		Events.player_hit.emit(HitInfo.make(7.0, HitInfo.KIND_MELEE, boss))
		await seconds(0.5)
		Events.boss_fell.emit(boss)
	await physics_frames(2)
	var snapshot := _log.snapshot()
	check(snapshot.has("tier"), "the run log has its tier")
	var tier: Dictionary = snapshot.get("tier", {})
	# The rooms: their type, the player's path, where the place came from.
	var rooms: Array = snapshot["rooms"]
	var fork_record: Dictionary = {}
	for room: Dictionary in rooms:
		if int(room.get("tier_room", 0)) == fork_room:
			fork_record = room
	check(fork_record.get("tier_type", "") == String(plan.type_of(fork_room)) and fork_record.get("path", "") == "stairs", "a room's type and the path chosen: %s" % [fork_record.get("tier_type", ""), ])
	check(str(fork_record.get("place_path", "")) != "", "and where its place came from")
	# The forks and the rewards.
	var forks: Array = tier.get("forks", [])
	check(not forks.is_empty() and (forks[0]["offered"] as Array).size() >= 2 and forks[0]["taken"] == "vent", "the fork: what was offered, the vents taken: %s" % [forks])
	var items: Array = tier.get("rewards", [])
	var choice_item: Dictionary = {}
	for item: Dictionary in items:
		if not (item["offered"] as Array).is_empty():
			choice_item = item
	check((choice_item.get("offered", []) as Array).size() == offered_count and offered_count == 3, "the stairs' choice of three offered: %s" % [choice_item])
	check(choice_item.get("taken", "") == String(taken_kind), "and the one taken")
	check(tier.has("scrap_run") and tier.has("scrap_meta"), "the scrap of the run and the meta file")
	# The modules: the critic's three numbers.
	var modules: Dictionary = tier.get("modules", {})
	check_eq(int(modules.get("dropped", 0)), 1, "one module dropped")
	check_eq(int(modules.get("picked", 0)), 1, "one picked up")
	var pick_sec: Array = modules.get("pick_sec", [])
	check(pick_sec.size() == 1 and float(pick_sec[0]) >= 0.9, "seconds from its drop to E: %s" % [pick_sec])
	check(float(modules.get("choice_sec", -1.0)) >= 0.15, "the seconds of the choice before the boss: %s" % modules.get("choice_sec"))
	check_eq(modules.get("choice", {}), {"module": String(picked), "chamber": chamber + 1}, "what was chosen, and where")
	# The boss.
	var boss_record: Dictionary = tier.get("boss", {})
	check_near(float(boss_record["damage_by_persona"].get("cook", 0.0)), 20.0, "the cook's blows", 0.01)
	check_near(float(boss_record["damage_by_persona"].get("cleaner", 0.0)), 7.0, "the cleaner's", 0.01)
	check_eq(int(boss_record.get("switches", 0)), 1, "one change of personality")
	check(float(boss_record.get("fight_sec", -1.0)) >= 0.4, "the fight's time: %s" % boss_record.get("fight_sec"))
	# The record: PlaytestExport's tier summary.
	var record := PlaytestExport.summary(snapshot)
	var summary: Dictionary = record.get("tier", {})
	check(summary.get("forks_taken", "") == "vent", "the record: the way taken")
	check_eq(int(summary["modules"]["picked"]), 1, "the record: picked")
	check(float(summary["modules"]["pick_sec_mean"]) >= 0.9, "the record: the mean seconds to E")
	check_eq(summary["modules"]["choice"], "%s@%d" % [picked, chamber + 1], "the record: the choice")
	check_eq(summary["boss"]["switches"], 1, "the record: the boss's changes")
	check_near(float(summary["boss"]["damage_by_persona"]["concierge"]), 0.0, "every personality there, the concierge 0", 0.001)
	check_eq(int(summary["rewards"]["offered"]), 1, "the record: one choice offered")
	check_eq(str(record["rooms"][0].get("path", "-")) != "-", true, "the record's rooms: their path")
	return true


func test_a_death_says_its_room_type_and_wave() -> bool:
	await _build()
	await _enter(TierPlan.FIGHT)
	# The stand-in hero has no Player of its own to tell of his death: told here.
	Events.player_died.emit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(3)
	check_eq(_director.state, RunDirector.State.DEAD, "control: the run ended in a death")
	var death := PlaytestExport.summary(_log.snapshot())["run"]["death"] as Dictionary
	check_eq(int(death.get("tier_room", 0)), _director.run.room, "the room of the tier")
	check_eq(death.get("tier_type", ""), "fight", "its type")
	check(int(death.get("wave", 0)) >= 1, "its wave: %s" % death.get("wave"))
	return true


func test_the_csv_tool_has_the_tier_s_columns() -> bool:
	var folder := ProjectSettings.globalize_path("user://test_tier_log_csv")
	DirAccess.make_dir_recursive_absolute(folder)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	var record := {
		"run": {"seed": 1, "death": {"tier_room": 4, "tier_type": "fight", "wave": 2}},
		"rooms": [{"level": 1, "room": 4, "tier_type": "fight", "path": "vent", "place_path": "stairs"}],
		"totals": {},
		"tier": {
			"time_sec": 300.0, "forks_taken": "vent>flats", "rewards": {"offered": 2, "taken": 2, "scrap_paid": 10},
			"scrap_run": 15, "scrap_meta": 40,
			"modules": {"dropped": 2, "picked": 1, "pick_sec": [3.5], "pick_sec_mean": 3.5, "choice_sec": 12.0, "choice": "arson@2"},
			"boss": {"fight_sec": 150.0, "switches": 4, "damage_by_persona": {"cook": 20.0, "cleaner": 5.0, "concierge": 0.0}},
		},
	}
	var file := FileAccess.open(folder.path_join("playtest_test.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(record))
	file.close()
	var output: Array = []
	var tool := ProjectSettings.globalize_path("res://").path_join("../tools/playtests_to_csv.py").simplify_path()
	var code := OS.execute("python", [tool, folder], output, true)
	check_eq(code, 0, "the tool ran: %s" % [output])
	var runs := FileAccess.get_file_as_string(folder.path_join("playtest_runs.csv"))
	var rooms := FileAccess.get_file_as_string(folder.path_join("playtest_rooms.csv"))
	for column: String in ["tier_time_sec", "forks_taken", "rewards_offered", "rewards_taken", "scrap_run", "scrap_meta", "modules_dropped", "modules_picked", "pick_sec_mean", "choice_sec", "choice", "death_tier_room", "death_tier_type", "death_wave", "boss_fight_sec", "boss_switches", "boss_damage_cook"]:
		check(runs.contains(column), "the runs' table: %s" % column)
	check(runs.contains("vent>flats") and runs.contains("arson@2"), "with the values")
	for column: String in ["tier_type", "path", "place_path"]:
		check(rooms.contains(column), "the rooms' table: %s" % column)
	return true
