## Task 6, the playtest record of the tier (the lead's list): the run log's
## "tier" and PlaytestExport's tier summary - the tier's time and each room's
## type, the player's path and where its place came from (R-36); the forks
## (offered, taken); the rewards (offered, taken); the scrap of the run and the
## meta file; the modules (after the author's review and the critic's: each
## one's fate - put in, scrap or not picked up - its chamber, what was there, how
## far from the hammer; the seconds from its drop to E and on its screen; the
## room of the first install), the purchase before the climb kept apart; each
## room's share of the drum's misfires; the death (room, type, wave); the boss
## (time, damage to the hero by personality, changes). And the CSV tool's
## columns for them.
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


## `shop_scrap` 0 or more: the screen before the climb, with that much scrap.
func _build(shop_scrap: int = -1) -> void:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 1.0)
	# No screen before the climb (§8а.14а): the run starts in room 1.
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	if shop_scrap >= 0:
		MetaStore.add_scrap(shop_scrap)
		Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 1.0)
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
	# Three elite rooms: a module put in over another (picked up 1 s on, its
	# screen open a moment), one to scrap, one left lying.
	var picked := &""
	var chamber := -1
	var replaced := &""
	var hammer := 0
	var install_room := 0
	for fate: String in ["installed", "scrap", "not_picked"]:
		await _enter(TierPlan.ELITE)
		await _clear()
		await seconds(1.0)
		if _director.get_pickups().is_empty() or fate == "not_picked":
			continue
		var pickup := _director.get_pickups()[0]
		var id := pickup.module_id
		pickup.picked.emit(pickup)
		await physics_frames(1)
		if fate == "installed":
			picked = id
			for index in _drum.drum.chamber_count():
				if _drum.drum.module_at(index) != ModuleDb.NONE and _drum.can_install(index, id):
					chamber = index
					break
			replaced = _drum.drum.module_at(chamber)
			hammer = _drum.drum.hammer
			install_room = int(_director.room_info().get("room", 0))
			OS.delay_msec(200)
			_director.install_carried(id, chamber)
		else:
			_director.scrap_carried()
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
	# The modules: each one's fate (the critic's list after the author's review).
	var modules: Dictionary = tier.get("modules", {})
	var module_items: Array = modules.get("items", [])
	check_eq(module_items.size(), 3, "three modules dropped: %s" % [module_items])
	check(chamber >= 0, "control: one put in over another")
	if module_items.size() == 3 and chamber >= 0:
		var first: Dictionary = module_items[0]
		check_eq(first["module"], String(picked), "the first: %s" % picked)
		check_eq(first["source"], "elite", "of an elite")
		check_eq(first["outcome"], "installed", "put in")
		check_eq(int(first["chamber"]), chamber + 1, "into its chamber")
		check_eq(first["replaced"], String(replaced), "over what was there")
		check_eq(int(first["from_hammer"]), posmod(chamber - hammer, _drum.drum.chamber_count()), "chambers from the hammer (a drum fired in order)")
		check(float(first["pick_sec"]) >= 0.9, "seconds from its drop to E: %s" % first["pick_sec"])
		check(float(first["screen_sec"]) >= 0.15, "seconds on its screen: %s" % first["screen_sec"])
		check_eq(module_items[1]["outcome"], "scrap", "the second to scrap")
		check(float(module_items[1]["screen_sec"]) >= 0.0, "its screen's seconds too")
		check_eq(module_items[2]["outcome"], "not_picked", "the third left lying")
	check_eq(int(modules.get("first_install_room", 0)), install_room, "the room of the first install")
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
	var summed: Dictionary = summary.get("modules", {})
	check_eq([summed.get("dropped"), summed.get("installed"), summed.get("scrapped"), summed.get("not_picked")], [3, 1, 1, 1], "the record: dropped, put in, scrap, left")
	check(float(summed.get("pick_sec_mean", -1.0)) >= 0.9, "the record: the mean seconds to E")
	check(float(summed.get("screen_sec_mean", -1.0)) >= 0.0, "the record: the mean seconds on the screen")
	check_eq(int(summed.get("first_install_room", 0)), install_room, "the record: the first install's room")
	var detail := "%s@%d<%s+%d" % [picked, chamber + 1, replaced, posmod(chamber - hammer, _drum.drum.chamber_count())]
	check(str(summed.get("detail", "")).begins_with(detail), "the record: %s in the detail: %s" % [detail, summed.get("detail")])
	check(record["rooms"][0].has("misfire_share"), "the record's rooms: the drum's misfire share")
	check_eq(summary["boss"]["switches"], 1, "the record: the boss's changes")
	check_near(float(summary["boss"]["damage_by_persona"]["concierge"]), 0.0, "every personality there, the concierge 0", 0.001)
	check_eq(int(summary["rewards"]["offered"]), 1, "the record: one choice offered")
	check_eq(str(record["rooms"][0].get("path", "-")) != "-", true, "the record's rooms: their path")
	return true


## Rules §8а.14а (the critic): what was bought before the climb, and the scrap
## there was, apart from the elites' modules.
func test_the_purchase_before_the_climb_is_kept_apart() -> bool:
	await _build(50)
	check_eq(_director.state, RunDirector.State.PREPARE, "control: the screen before the climb")
	check(_director.buy_module(), "a module bought")
	var id := _director.offered_module()
	var chamber := -1
	for index in _drum.drum.chamber_count():
		if _drum.can_install(index, id):
			chamber = index
			break
	_director.install_carried(id, chamber)
	await physics_frames(3)
	var tier: Dictionary = _log.snapshot().get("tier", {})
	check_eq(tier.get("climb", {}), {"bought": "module", "price": 40, "scrap_before": 50}, "the purchase and the scrap there was")
	var summary: Dictionary = PlaytestExport.summary(_log.snapshot()).get("tier", {})
	check_eq(int(summary["modules"]["dropped"]), 0, "not one of the elites' modules")
	check_eq(int(summary["modules"]["first_install_room"]), 0, "nor their first install")
	check_eq(summary["climb"].get("module", ""), String(id), "the climb's module apart")
	check_eq(summary["climb"].get("outcome", ""), "installed", "put in")
	await _build(10)
	_director.skip_shop()
	await physics_frames(2)
	tier = _log.snapshot().get("tier", {})
	check_eq(tier.get("climb", {}), {"bought": "none", "price": 0, "scrap_before": 10}, "nothing bought, and the scrap there was")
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
		"rooms": [{"level": 1, "room": 4, "tier_type": "fight", "path": "vent", "place_path": "stairs", "misfire_share": 0.25}],
		"totals": {},
		"tier": {
			"time_sec": 300.0, "forks_taken": "vent>flats", "rewards": {"offered": 2, "taken": 2, "scrap_paid": 10},
			"scrap_run": 15, "scrap_meta": 40,
			"modules": {"dropped": 3, "installed": 1, "scrapped": 1, "not_picked": 1, "pick_sec": [3.5, 2.0], "pick_sec_mean": 2.75,
				"screen_sec": [12.0, 4.0], "screen_sec_mean": 8.0, "first_install_room": 3, "detail": "arson@2<wave+1; chain:scrap; stun:left"},
			"climb": {"bought": "hp", "price": 25, "scrap_before": 60, "module": ""},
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
	for column: String in ["tier_time_sec", "forks_taken", "rewards_offered", "rewards_taken", "scrap_run", "scrap_meta", "modules_dropped", "modules_installed", "modules_scrapped", "modules_not_picked", "pick_sec_mean", "screen_sec_mean", "first_install_room", "modules_detail", "climb_bought", "climb_scrap_before", "climb_module", "death_tier_room", "death_tier_type", "death_wave", "boss_fight_sec", "boss_switches", "boss_damage_cook"]:
		check(runs.contains(column), "the runs' table: %s" % column)
	check(runs.contains("vent>flats") and runs.contains("arson@2<wave+1"), "with the values")
	for column: String in ["tier_type", "path", "place_path", "misfire_share"]:
		check(rooms.contains(column), "the rooms' table: %s" % column)
	return true
