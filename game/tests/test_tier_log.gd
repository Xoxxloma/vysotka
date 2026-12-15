## Task 6, the playtest record of the tier (the lead's list): the run log's
## "tier" and PlaytestExport's tier summary - the tier's time and each room's
## type, the player's path and where its place came from (R-36); the forks
## (offered, taken); the rewards (offered, taken); the scrap of the run and the
## meta file; the modules (after the author's review and the critic's: each
## one's fate - put in, scrap or not picked up - its chamber, what was there, how
## far from the hammer; the seconds from its drop to E and on its screen; the
## room of the first install), the purchase before the climb kept apart; each
## room's share of the drum's misfires; the death (room, type, wave); the boss
## (time, damage to the hero by personality, changes; task 7, rules §7а.11: the
## seconds of each phase, her damage by turn, the hero's by her attack, the
## shield's breaks by cause, the windows for punishing and the hits in them, the
## drum's stuns that hastened a change, the attempt she fell on, counted in the
## meta file). And the CSV tool's columns for them.
extends TestCase

const SOURCE := &"test_tier_log"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const BossStub := preload("res://tests/stubs/stub_seeded_boss.gd")
const META := "user://test_tier_log_meta.cfg"


## Rules §8л.4: the screen before the climb and its purchases are `meta/perks` 0's.
## The record of §8ж.6 by the tables of §8ж.1 (its counts quote them): tier 1's
## brutes as the table has them (§8ям.12б's roles/brute_share 2 is test_brute_share31's).
func pinned() -> Dictionary:
	return {&"meta/perks": 0.0, &"roles/brute_share": 1.0}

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


## Whose guard broke, as the log reads it: its role, an elite or not.
class GuardedStub:
	extends Node3D

	var role: StringName = &"brute"
	var is_elite: bool = false


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	Tuning.set_value(&"drum/preset", 1.0)
	Upgrades.clear()


## `shop_scrap` 0 or more: the screen before the climb, with that much scrap.
## `preset` 3 or 4: the rewards of §8б (task 8).
func _build(shop_scrap: int = -1, preset: int = 1) -> void:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", float(preset))
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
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


## Rules §8в.15 (task 10): the waves of a tier's room as the director lays
## them - by default (task 32 T1: the author's balance) 0.6 and 20 s: a fight's
## next at 40 % alive, the horde's at half, every wave's timeout 20 s; at the old
## 1 and 45 s the whole wave and 45 s.
func test_the_tiers_waves_keep_the_knobs_of_pressure() -> bool:
	await _build()
	await _enter(TierPlan.FIGHT)
	var waves: Array[WaveDef] = _waves.get(&"_waves")
	check(not waves.is_empty() and waves.all(func(wave: WaveDef) -> bool: return is_equal_approx(wave.timeout, 20.0) and is_equal_approx(wave.next_share, 0.4)), "§8в.15 by default a fight: 20 s, 40 % alive")
	await _enter(TierPlan.HORDE)
	waves = _waves.get(&"_waves")
	check(not waves.is_empty() and waves.all(func(wave: WaveDef) -> bool: return is_equal_approx(wave.timeout, 20.0) and is_equal_approx(wave.next_share, 0.5)), "§8в.15 the horde: 20 s, its half")
	Tuning.add_modifier(SOURCE, &"tier/wave_next_share", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"tier/wave_timeout", Tuning.Op.SET, 45.0)
	await _enter(TierPlan.FIGHT)
	waves = _waves.get(&"_waves")
	check(not waves.is_empty() and waves.all(func(wave: WaveDef) -> bool: return is_equal_approx(wave.timeout, 45.0) and wave.next_share < 0.0), "at the old 1 and 45: 45 s, the whole wave")
	return true


## Rules §8в.15 (R-52): with `tier/late_specials` 1 a fight of the second half
## brings 1-2 kamikazes or jumpers in its last wave - their own scenes.
func test_the_late_specials_come_in_the_last_wave() -> bool:
	await _build()
	Tuning.add_modifier(SOURCE, &"tier/late_specials", Tuning.Op.SET, 1.0)
	var plan := _director.run.tier
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == TierPlan.FIGHT:
			plan.rooms[room - 1]["second_half"] = true
			_director.run.room = room
			break
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	var waves: Array[WaveDef] = _waves.get(&"_waves")
	var names := func(wave: WaveDef) -> Array:
		return wave.expand().map(func(scene: PackedScene) -> String: return scene.resource_path.get_file())
	var last: Array = names.call(waves[-1])
	var specials := last.filter(func(file: String) -> bool: return file == "jumper.tscn" or file == "kamikaze.tscn")
	check(specials.size() >= 1 and specials.size() <= 2, "R-52 1-2 in the last wave: %s" % [last])
	check(specials.count("kamikaze.tscn") <= 1, "§7 one kamikaze at most")
	check(not (names.call(waves[0]) as Array).has("jumper.tscn") and not (names.call(waves[0]) as Array).has("kamikaze.tscn"), "none in the first")
	return true


## Rules §8в.17 (task 10): what broke the brute's armour - a shot or a hazard -
## in the room's list and the tier's counts; an elite's shield beside it.
func test_the_record_of_the_guards_broken() -> bool:
	await _build()
	await _enter(TierPlan.FIGHT)
	var brute := GuardedStub.new()
	add_node(brute)
	Events.guard_broken.emit(brute, Guards.ARMOR, Guards.CAUSE_SHOT)
	Events.guard_broken.emit(brute, Guards.ARMOR, Guards.CAUSE_HAZARD)
	Events.guard_broken.emit(brute, Guards.SHIELD, Guards.CAUSE_BEHIND)
	var snapshot := _log.snapshot()
	var rooms: Array = snapshot["rooms"]
	var broken: Array = rooms[-1].get("guards_broken", [])
	check_eq(broken.size(), 3, "§8в.17 three in the room")
	if broken.size() == 3:
		check_eq([broken[0]["guard"], broken[0]["cause"]], ["armor", "shot"], "the armour by a shot")
		check_eq([broken[1]["guard"], broken[1]["cause"]], ["armor", "hazard"], "the armour by a hazard")
		check_eq(broken[0]["role"], "brute", "whose")
		check(broken[0].has("t") and broken[0].has("elite"), "when, and an elite or not")
	check_eq(snapshot["tier"].get("guards", {}), {"armor": {"shot": 1, "hazard": 1}, "shield": {"behind": 1}}, "§8в.17 the tier's counts")
	return true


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
		boss.emit_signal(&"persona_changed", &"cleaner", &"start")  # 47.5: a short entrance's head, turned as she enters.
		for blow in 2: Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_MELEE, boss))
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
	check_eq([int(boss_record.get("switches", 0)), str(boss_record.get("first_persona", ""))], [1, "cleaner"], "one change of personality; 47.5: her start's turn none, first_persona the head she began with")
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
## Rules §8ж.6 (task 14): every room the hero's health as he came in and as he
## left (the room in progress: now), its kills by role; the tier its kills, all
## and by role, the room of the first brute and when; what «Нанорем» gave back,
## in the room and in the tier.
func test_the_record_of_task_14() -> bool:
	await _build()
	# §8як.17: the record of the tables alone (the rare roles' shares off here).
	for key: StringName in [&"roles/healer_from", &"roles/jumper_from", &"roles/kamikaze_every"]:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, 99.0)
	var health := _player.health
	await _enter(TierPlan.SKIRMISH, TierPlan.FLATS)
	var skirmish_room := _director.run.room
	await _clear()
	_director.run.upgrades[Upgrades.NANOREM] = 1
	var low := health.max_hp * 0.3 - 1000.0
	health.hp = low
	await _enter(TierPlan.FIGHT, TierPlan.FLATS)
	var fight_room := _director.run.room
	await _clear()
	await physics_frames(Engine.physics_ticks_per_second)
	var record := _log.snapshot()
	var rooms: Array = record["rooms"]
	# The last record of its number: the run begins in room 1, which may be the skirmish entered again.
	var skirmish: Dictionary = rooms.filter(func(room: Dictionary) -> bool: return room["tier_room"] == skirmish_room)[-1]
	var fight: Dictionary = rooms[-1]
	check_eq(fight["tier_room"], fight_room, "control: the fight is the room in progress")
	check_near(skirmish["hp_enter"], health.max_hp, "§8ж.6 the skirmish: the health as he came in")
	check_near(skirmish["hp_exit"], low, "and as he left")
	check_near(skirmish["hp_max"], health.max_hp, "and its most")
	check_near(skirmish["nanorem_healed"], 0.0, "«Нанорем» not taken there: nothing")
	check_near(fight["hp_enter"], low, "the fight: as he came in")
	check(float(fight["hp_exit"]) > low + 0.5, "the room in progress: the health now, «Нанорем» at work: %.2f" % float(fight["hp_exit"]))
	check_near(fight["nanorem_healed"], float(fight["hp_exit"]) - low, "§8ж.6 what «Нанорем» gave back in the room", 0.02)
	check_eq(skirmish["kills_by_role"], {"creep": 14, "shooter": 1}, "§8ж.6 the skirmish's kills by role (§8ж.1: 8, 6 + a shooter)")
	check_eq(fight["kills_by_role"], {"creep": 20, "shooter": 2, "brute": 1}, "the fight's (8, 6 + 2 shooters, 6 + a brute)")
	var tier: Dictionary = record["tier"]
	check_eq(tier["kills_total"], 38, "§8ж.6 the tier's kills, all")
	check_eq(tier["kills_by_role"], {"creep": 34, "shooter": 3, "brute": 1}, "and by role")
	check_eq(tier["first_brute_room"], fight_room, "§8ж.6 the first brute's room")
	check(float(tier["first_brute_sec"]) >= 0.0, "and when it came")
	check_near(tier["nanorem_healed"], fight["nanorem_healed"], "«Нанорем» in the tier", 0.02)
	var short := PlaytestExport.summary(record)
	var last: Dictionary = (short["rooms"] as Array)[-1]
	check(last.has("hp_enter") and last.has("hp_exit") and last.has("kills_by_role") and last.has("nanorem_healed"), "the playtest record's rooms carry them")
	check_eq((short["tier"] as Dictionary).get("first_brute_room"), fight_room, "and its tier")
	check_eq((short["tier"] as Dictionary).get("kills_total"), 38, "its kills")
	_director.run.upgrades.erase(Upgrades.NANOREM)
	return true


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
	# Rules §8в.16в: two purchases - one record, "hp+module", the prices summed.
	Tuning.add_modifier(SOURCE, &"meta/purchases", Tuning.Op.SET, 2.0)
	await _build(100)
	check(_director.buy_hp(), "the health")
	check(_director.buy_module(), "and the module")
	id = _director.offered_module()
	for index in _drum.drum.chamber_count():
		if _drum.can_install(index, id):
			_director.install_carried(id, index)
			break
	await physics_frames(3)
	tier = _log.snapshot().get("tier", {})
	check_eq(tier.get("climb", {}), {"bought": "hp+module", "price": 65, "scrap_before": 100}, "§8в.16в both in one record")
	summary = PlaytestExport.summary(_log.snapshot()).get("tier", {})
	check_eq(summary["climb"].get("module", ""), String(id), "the climb's module")
	return true


## Rules §7а.11 (task 7): the record of the fight with the boss.
func test_the_record_of_the_boss_fight() -> bool:
	await _build()
	await _enter(TierPlan.BOSS)
	await physics_frames(5)
	var boss: Node3D = null
	for enemy in _waves.get_enemies():
		if enemy.has_method(&"seed_with"):
			boss = enemy
	check(boss != null, "control: the boss's stand-in came")
	if boss == null:
		return true
	check_eq(MetaStore.boss_attempts(), 1, "§7а.11 her fight counted in the meta file")
	var hero := func(amount: float) -> void:
		Events.enemy_hit.emit(boss, HitInfo.make(amount, HitInfo.KIND_MELEE, _player))
	hero.call(30.0)
	boss.emit_signal(&"turn_ended", &"cook", 30.0)
	await seconds(0.5)
	boss.emit_signal(&"phase_changed", 2)
	boss.call(&"change_persona", &"concierge")
	boss.emit_signal(&"shield_raised")
	boss.emit_signal(&"shield_broken", &"thrown")
	boss.emit_signal(&"shield_broken", &"change")
	# A window after a big blow: two hits in it, one after it closed; a second window unused.
	boss.emit_signal(&"window_opened", &"slam", 1.0)
	hero.call(10.0)
	hero.call(10.0)
	await seconds(1.2)
	hero.call(10.0)
	boss.emit_signal(&"window_opened", &"mop", 0.8)
	boss.emit_signal(&"change_hastened", 5.0)
	Events.player_hit.emit(HitInfo.make(12.0, HitInfo.KIND_AREA, boss, Vector3.FORWARD, 0.0, &"boil"))
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_CONTACT, boss, Vector3.FORWARD, 0.0, &"knife"))
	boss.emit_signal(&"phase_changed", 3)
	# Past the mop's window: this hit is no punishment.
	await seconds(1.0)
	hero.call(15.0)
	Events.boss_fell.emit(boss)
	await physics_frames(2)
	var record: Dictionary = _log.snapshot()["tier"]["boss"]
	var phases: Dictionary = record.get("phase_sec", {})
	check(float(phases.get("1", 0.0)) >= 0.45 and float(phases.get("1", 0.0)) < 0.8, "§7а.11 phase 1's seconds: %s" % [phases])
	check(float(phases.get("2", 0.0)) >= 1.15, "phase 2's: %s" % [phases])
	check(float(phases.get("3", 0.0)) >= 0.95 and float(phases.get("3", 0.0)) < 1.4, "phase 3's, to her fall: %s" % [phases])
	check_eq(int(record.get("phase_reached", 0)), 3, "the phase reached")
	var turns: Array = record.get("turns", [])
	check(turns.size() == 2 and turns[0]["who"] == "cook" and is_equal_approx(float(turns[0]["damage"]), 30.0), "§7а.11 her damage in the cook's turn (turn_ended): %s" % [turns])
	check(turns.size() == 2 and turns[1]["who"] == "concierge" and is_equal_approx(float(turns[1]["damage"]), 45.0), "and in her last turn, ended by her fall: %s" % [turns])
	check(turns.size() == 2 and int(turns[0]["phase"]) == 1 and int(turns[1]["phase"]) == 2, "R-38 each turn in the phase it began in (the last began in 2, fell in 3): %s" % [turns])
	var by_attack: Dictionary = record.get("damage_by_attack", {})
	check(is_equal_approx(float(by_attack.get("boil", 0.0)), 12.0) and is_equal_approx(float(by_attack.get("knife", 0.0)), 5.0), "§7а.11 the hero's damage by her attack: %s" % [by_attack])
	check_eq(record.get("shield", {}), {"raised": 1, "broken": {"thrown": 1, "change": 1}}, "§7а.11 the shield raised, broken by its causes")
	var windows: Dictionary = record.get("windows", {})
	check_eq([windows.get("opened"), windows.get("used"), windows.get("hits")], [2, 1, 2], "§7а.11 two windows, one used, two hits in it: %s" % [windows])
	check_eq(windows.get("by_attack", {}).get("slam", {}), {"opened": 1, "used": 1}, "the slam's window used")
	check_eq(int(record.get("hastened", 0)), 1, "§7а.11 one change hastened by the drum's stun")
	check_eq([record.get("attempt"), record.get("won_on_attempt")], [1, 1], "§7а.11 she fell on the first attempt")
	var summary: Dictionary = PlaytestExport.summary(_log.snapshot())["tier"]["boss"]
	check_near(float(summary["turn_damage"]["cook"]), 30.0, "the record: her damage in the cook's turns", 0.01)
	check_near(float(summary["turn_damage"]["concierge"]), 45.0, "in the concierge's", 0.01)
	check_eq(summary["shield"], {"raised": 1, "wave": 0, "thrown": 1, "change": 1}, "the record: the shield by cause")
	check_eq(summary["phase_reached"], 3, "the record: the phase reached")
	check_eq(summary["won_on_attempt"], 1, "the record: the attempt")
	# A second fight: the count goes on in the meta file.
	await _enter(TierPlan.BOSS)
	check_eq(MetaStore.boss_attempts(), 2, "the second fight: attempt 2")
	return true


## Q-20 and R-38 (QA on ba2b069): her last turn, which the Boss reports at her
## fall with the felling blow in it, is recorded once - the blow's hit coming
## after adds no row; a switch that begins a phase sends phase_changed before
## the turn_ended of the turn it ends, and that turn stays in the phase it began in.
func test_her_last_turn_once_and_a_turn_in_the_phase_it_began() -> bool:
	await _build()
	await _enter(TierPlan.BOSS)
	await physics_frames(5)
	var boss: Node3D = null
	for enemy in _waves.get_enemies():
		if enemy.has_method(&"seed_with"):
			boss = enemy
	check(boss != null, "control: the boss's stand-in came")
	if boss == null:
		return true
	var hero := func(amount: float) -> void:
		Events.enemy_hit.emit(boss, HitInfo.make(amount, HitInfo.KIND_MELEE, _player))
	hero.call(20.0)
	# The switch out of phase 1, as the Boss does it: the phase first, then the turn.
	boss.emit_signal(&"phase_changed", 2)
	boss.emit_signal(&"turn_ended", &"cook", 20.0)
	boss.call(&"change_persona", &"cleaner")
	hero.call(10.0)
	# Her fall: turn_ended with the felling blow (15) in it, the blow's hit after.
	boss.emit_signal(&"turn_ended", &"cleaner", 25.0)
	hero.call(15.0)
	Events.boss_fell.emit(boss)
	await physics_frames(2)
	var turns: Array = _log.snapshot()["tier"]["boss"].get("turns", [])
	check_eq(turns.size(), 2, "Q-20 two turns, her last once: %s" % [turns])
	check(turns.filter(func(t: Dictionary) -> bool: return t.get("last", false)).is_empty(), "no row of the record's own when she reported her last turn")
	if turns.size() == 2:
		check_eq([turns[0]["who"], int(turns[0]["phase"])], ["cook", 1], "R-38 the cook's turn in phase 1, where it began")
		check_eq([turns[1]["who"], int(turns[1]["phase"])], ["cleaner", 2], "the cleaner's in phase 2")
		check(is_equal_approx(float(turns[1]["damage"]), 25.0), "her last turn's damage as she reported it, the felling blow once")
	return true


## Rules §8б.24 (task 8): every choice - an upgrade here: what was offered, what
## was taken, the screen's seconds, the room (to set the rooms before and after
## it side by side); what the path taken at a fork did; the fists' factors from
## the upgrades at the boss's door. And the record's summary of them.
func test_the_record_of_the_choices_of_8b() -> bool:
	await _build(-1, DrumPresets.STEP_3)
	check(_director.rewards_on(), "control: §8б")
	_director.run.fighting_cleared = 1
	await _enter(TierPlan.FIGHT)
	await _clear()
	var pickups := _director.get_upgrade_pickups()
	check_eq(pickups.size(), 1, "control: an upgrade lies")
	if pickups.is_empty():
		return true
	pickups[0].taken.emit(pickups[0])
	await physics_frames(1)
	var offered := _director.offered_upgrades()
	OS.delay_msec(200)
	_director.take_upgrade(offered[0])
	await physics_frames(1)
	var room := _director.run.room
	var choices: Array = _log.snapshot()["tier"].get("choices", [])
	check_eq(choices.size(), 1, "§8б.24 one choice")
	if choices.size() == 1:
		var item: Dictionary = choices[0]
		var names: Array[String] = []
		for id in offered:
			names.append(String(id))
		check_eq([item["kind"], item["offered"], item["taken"], int(item["room"]), item["type"]], ["upgrade", names, String(offered[0]), room, "fight"], "what was offered, taken, in which room")
		check(float(item["screen_sec"]) >= 0.15, "the screen's seconds: %s" % item["screen_sec"])
	# A fork: what the path taken did to the run after it.
	var plan := _director.run.tier
	var fork: int = plan.forks()[0]
	_director.run.room = fork
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	await _clear()
	var edits: Dictionary = _director.get(&"_fork_edits")
	var taken: StringName = edits.keys()[0] if not edits.is_empty() else &""
	var expected := TierPlan.edit_text(edits.get(taken, {}), plan.rooms.duplicate(true))
	for door in _arena.get_doors():
		if door.is_open() and door.kind == taken:
			door.entered.emit(taken)
	await physics_frames(3)
	var forks: Array = _log.snapshot()["tier"].get("forks", [])
	check(not forks.is_empty() and forks[-1]["taken"] == String(taken), "control: the fork taken: %s" % [forks])
	if not forks.is_empty():
		check_eq(forks[-1].get("change", "?"), expected, "§8б.18 what %s did" % taken)
	# The boss's door: the fists' factors from the upgrades (§8б.15).
	_director.run.upgrades = {Upgrades.KAREPIN: 2, Upgrades.REFLEX: 1, Upgrades.SYNAPSE: 1} as Dictionary[StringName, int]
	await _enter(TierPlan.BOSS)
	var fists: Dictionary = _log.snapshot()["tier"].get("fists_at_boss", {})
	check_eq(fists, {"damage": 1.3, "tempo": 1.2, "product": 1.56}, "§8б.24 at her door: «Карепин» ×2, «Рефлекс» ×1")
	var summary: Dictionary = PlaytestExport.summary(_log.snapshot())["tier"]
	check_eq(int(summary["choices"]["upgrades"]), 1, "the record: one upgrade taken")
	check_eq(summary["choices"]["detail"], "upgrade:%s@%d" % [offered[0], room], "the record's line of the choices")
	check_eq(summary["fists_at_boss"], fists, "and the fists at her door")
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
		"rooms": [{"level": 1, "room": 4, "tier_type": "fight", "path": "vent", "place_path": "stairs", "misfire_share": 0.25,
			"hp_enter": 90.0, "hp_exit": 41.0, "kills_by_role": {"creep": 20, "brute": 1}, "nanorem_healed": 4.5}],
		"totals": {},
		"tier": {
			"time_sec": 300.0, "forks_taken": "vent>flats", "rewards": {"offered": 2, "taken": 2, "scrap_paid": 10},
			"scrap_run": 15, "scrap_meta": 40,
			"modules": {"dropped": 3, "installed": 1, "scrapped": 1, "not_picked": 1, "pick_sec": [3.5, 2.0], "pick_sec_mean": 2.75,
				"screen_sec": [12.0, 4.0], "screen_sec_mean": 8.0, "first_install_room": 3, "detail": "arson@2<wave+1; chain:scrap; stun:left"},
			"climb": {"bought": "hp", "price": 25, "scrap_before": 60, "module": ""},
			"boss": {"fight_sec": 150.0, "switches": 4, "damage_by_persona": {"cook": 20.0, "cleaner": 5.0, "concierge": 0.0},
				"phase_sec": {"1": 45.0, "2": 60.0, "3": 45.0}, "phase_reached": 3,
				"turns": [{"who": "cook", "damage": 300.0, "phase": 1}], "turn_damage": {"cook": 300.0, "cleaner": 0.0, "concierge": 0.0},
				"damage_by_attack": {"boil": 12.0, "knife": 5.0}, "shield": {"raised": 2, "wave": 1, "thrown": 1, "change": 0},
				"windows": {"opened": 6, "used": 4, "hits": 9}, "hastened": 2, "attempt": 3, "won_on_attempt": 3},
			"forks": [{"room": 2, "offered": ["stairs", "flats"], "taken": "flats", "change": "fight>elite"}],
			"choices": {"upgrades": 2, "augments": 1, "screen_sec_mean": 6.5, "detail": "upgrade:karepin@3; augment:lunge@4>2"},
			"fists_at_boss": {"damage": 1.3, "tempo": 1.2, "product": 1.56},
			"guards": {"armor": {"shot": 3, "hazard": 2}, "shield": {"behind": 1, "knocked": 1}},
			"kills_total": 43, "kills_by_role": {"brute": 3, "creep": 40}, "first_brute_room": 2, "first_brute_sec": 61.5, "nanorem_healed": 12.0,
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
	for column: String in ["tier_time_sec", "forks_taken", "rewards_offered", "rewards_taken", "scrap_run", "scrap_meta", "modules_dropped", "modules_installed", "modules_scrapped", "modules_not_picked", "pick_sec_mean", "screen_sec_mean", "first_install_room", "modules_detail", "climb_bought", "climb_scrap_before", "climb_module", "death_tier_room", "death_tier_type", "death_wave", "boss_fight_sec", "boss_switches", "boss_damage_cook",
			"boss_phase1_sec", "boss_phase3_sec", "boss_phase_reached", "boss_turn_damage_cook", "boss_turns", "boss_damage_by_attack",
			"boss_shield_raised", "boss_shield_wave", "boss_shield_thrown", "boss_shield_change", "boss_windows", "boss_windows_used",
			"boss_window_hits", "boss_hastened", "boss_attempt", "boss_won_on_attempt",
			"upgrades_taken", "augments_taken", "choice_screen_sec_mean", "choices_detail", "forks_changes",
			"fists_at_boss_damage", "fists_at_boss_tempo", "fists_at_boss_product",
			"kills_total", "kills_by_role", "first_brute_room", "first_brute_sec", "nanorem_healed",
			"armor_broken_by_shot", "armor_broken_by_hazard", "shields_broken"]:
		check(_header(runs).has(column), "the runs' table: %s" % column)
	# The row's last three (a quoted field before them may hold a ";").
	var values := runs.get_slice("\n", 1).strip_edges().split(";")
	var header := _header(runs)
	check_eq(header.slice(-3), PackedStringArray(["armor_broken_by_shot", "armor_broken_by_hazard", "shields_broken"]), "the last three columns")
	check_eq(values.slice(-3), PackedStringArray(["3", "2", "2"]), "§8в.17 the armour by a shot 3, by a hazard 2; shields 2")
	check(runs.contains("vent>flats") and runs.contains("arson@2<wave+1"), "with the values")
	check(runs.contains("boil:12.0 knife:5.0") and runs.contains("cook:300.0"), "the boss's with theirs")
	check(runs.contains("upgrade:karepin@3; augment:lunge@4>2") and runs.contains("flats:fight>elite") and runs.contains("1.56"), "§8б.24 the choices', the forks' and the fists' values")
	for column: String in ["tier_type", "path", "place_path", "misfire_share", "hp_enter", "hp_exit", "kills_by_role", "nanorem_healed"]:
		check(_header(rooms).has(column), "the rooms' table: %s" % column)
	check(runs.contains("creep:40 brute:3") and rooms.contains("creep:20 brute:1"), "§8ж.6 the kills by role in one cell, most first")
	return true


## The columns of a CSV table (the tool writes ";" and a BOM for Excel): its first
## line, exactly - no column found inside another's name.
func _header(table: String) -> PackedStringArray:
	return table.get_slice("
", 0).strip_edges().trim_prefix("﻿").split(";")
