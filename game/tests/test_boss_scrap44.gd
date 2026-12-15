## Rules §8б.17 (task 44.4, the author 10 Dec: «вноси всё, что запланировано»):
## scrap for a boss's phases - each phase of the Trio or the Brigade crossed and its
## fall reward/scrap_boss_phase 25 (tier 2 ×t2/scrap 1.5: 38, half up), three a
## fight; at once and kept (the meta's scrap as it comes); the psychosis multiplier
## and so «Навар» not on it, «Старьёвщик» on it; «ЛОМ +25» as a room's; the tier's
## record each payout - its room, its moment, its scrap. A leap of two phases pays
## both. The director with the real Trio / Brigade, the rest stand-ins.
extends TestCase

const SOURCE := &"test_boss_scrap44"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META := "user://test_boss_scrap44_meta.cfg"


func pinned() -> Dictionary:
	return {&"meta/perks": 0.0}.merged(OLD_PSYCHOSIS)

var _director: RunDirector
var _waves: WaveDirector
var _drum: DrumController
var _log: RunLog
var _captions: Array[String] = []


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A tier's run with the drum and the record; the Trio or (tier 2) the Brigade the boss.
func _build(tier: int = 1) -> void:
	tree.paused = false
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 2.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_knob(&"boss/intro", 0.0)
	_knob(&"boss2/intro", 0.0)
	_knob(&"t2boss/brigade", 1.0)
	_knob(&"psychosis/start_accumulated", 0.0)
	MetaPerks.open_tier(2)
	var arena := Arena.new()
	add_node(arena)
	var player := CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100000.0
	health.hp = 100000.0
	player.add_child(health)
	add_node(player)
	player.global_position = Vector3(0.0, 0.0, 6.0)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	scenes[RunDirector.BOSS] = load(RunDirector.BOSS_SCENE_PATH) as PackedScene
	_director.setup(arena, player, _waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_log = RunLog.new()
	add_node(_log)
	_log.setup(_director, _drum, player, _waves)
	_captions = []
	if not Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.connect(_on_caption)
	_director.begin(4417)
	await physics_frames(3)
	if tier == 2:
		# At its boss: the Brigade's room is started by it.
		_director.call(&"_enter_tier", 2, true)
		await physics_frames(5)
		return
	var plan := _director.run.tier
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == TierPlan.BOSS:
			_director.run.room = room
			break
	_director.call(&"_start_tier_room")
	await physics_frames(5)


func _boss_of(type: Variant) -> Node:
	for enemy in _waves.get_enemies():
		if is_instance_of(enemy, type):
			return enemy
	return null


func _payouts() -> Array:
	return _log.tier_snapshot().get("boss_scrap", [])


func test_the_number_comes_from_the_rules() -> bool:
	check_near(TierRewards.TUNING[&"reward/scrap_boss_phase"], 25.0, "§8б.17 reward/scrap_boss_phase 25")
	return true


func test_the_trio_s_phases_and_fall_25_each_no_psychosis_multiplier() -> bool:
	await _build()
	check_eq(_director.room_type(), TierPlan.BOSS, "control: the boss's room")
	var boss := _boss_of(Boss) as Boss
	check(boss != null, "control: the Trio there")
	if boss == null:
		return true
	# 75: a room's scrap ×2 (§8в.12, «Навар» lifts it) - not this one.
	_drum.set_psychosis_total(75.0)
	var run_before := _director.run.scrap
	var meta_before := MetaStore.scrap()
	boss.call(&"_enter_phase", 2)
	await physics_frames(1)
	check_eq(_director.run.scrap - run_before, 25, "§8б.17 phase 2: 25 at once")
	check_eq(MetaStore.scrap() - meta_before, 25, "§8б.17 kept as it comes: the meta's scrap now (a death after keeps it)")
	check(_captions.has("ЛОМ +25"), "§8б.17 «ЛОМ +25» as a room's: %s" % [_captions])
	boss.call(&"_enter_phase", 3)
	await physics_frames(1)
	Events.boss_fell.emit(boss)
	await physics_frames(2)
	check_eq(_director.run.scrap - run_before, 75, "§8б.17 phase 3 and her fall: three payouts, 75")
	check(not _captions.any(func(text: String) -> bool: return text.contains("×")), "§8б.17 no psychosis multiplier on it: %s" % [_captions])
	var room := _director.run.room
	check_eq(_payouts(), [
		{"room": room, "at": "phase_2", "scrap": 25}, {"room": room, "at": "phase_3", "scrap": 25},
		{"room": room, "at": "fall", "scrap": 25},
	], "§12 the tier's record: each payout, its room and moment")
	return true


func test_the_brigade_on_tier_two_38_a_leap_pays_both() -> bool:
	await _build(2)
	check_eq(_director.run.level, 2, "control: tier 2")
	var brigade := _boss_of(Brigade) as Brigade
	check(brigade != null, "control: the Brigade there")
	if brigade == null:
		return true
	var before := _director.run.scrap
	brigade.phase_changed.emit(3)
	await physics_frames(1)
	check_eq(_director.run.scrap - before, 76, "§8б.17 tier 2: 25 × 1.5 = 38 (half up); a leap 1 → 3 pays both phases")
	brigade.fell.emit()
	await physics_frames(2)
	check_eq(_director.run.scrap - before, 114, "§8б.17 its fall: three payouts, 114")
	check_eq(_payouts().map(func(one: Dictionary) -> String: return "%s %d" % [one["at"], one["scrap"]]), ["phase_2 38", "phase_3 38", "fall 38"], "§12 the record")
	return true


func test_the_scavenger_on_it_its_caption_the_payout() -> bool:
	await _build()
	var boss := _boss_of(Boss) as Boss
	check(boss != null, "control: the Trio there")
	if boss == null:
		return true
	Tuning.add_modifier(SOURCE, &"reward/scavenger", Tuning.Op.SET, 0.2)
	var before := _director.run.scrap
	boss.call(&"_enter_phase", 2)
	await physics_frames(1)
	check_eq(_director.run.scrap - before, 30, "§8б.17 «Старьёвщик» on it: 25 + 20 %")
	check(_captions.has("ЛОМ +25"), "the caption the payout's")
	return true
